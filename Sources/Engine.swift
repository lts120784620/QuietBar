import Foundation

enum Playback: Equatable {
    case idle, unknown, ad, music

    static func classify(_ value: String) -> Playback {
        let uri = value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let fields = uri.split(separator: ":", omittingEmptySubsequences: false)
        if fields.count >= 2, fields[0] == "spotify" {
            switch fields[1] {
            case "ad", "advertisement": return .ad
            case "track", "episode", "local", "chapter": return fields.count > 2 ? .music : .unknown
            default: return .unknown
            }
        }
        if let url = URL(string: uri), url.host == "open.spotify.com" {
            let path = url.pathComponents.dropFirst().drop(while: { $0.hasPrefix("intl-") })
            if let kind = path.first, path.count >= 2 {
                return classify("spotify:" + kind + ":item")
            }
        }
        return .unknown
    }
}

protocol AudioPlayer {
    func playback() throws -> Playback
    func volume() throws -> Int
    func change(from: Int, to: Int) throws -> Bool
}

final class Engine {
    let defaults: UserDefaults
    private let key = "volumeBeforeMute"
    private var override = false
    private var unknownSince: TimeInterval?
    private var testEnd: TimeInterval?
    private(set) var saved: Int? {
        didSet {
            if let saved { defaults.set(saved, forKey: key) }
            else { defaults.removeObject(forKey: key) }
        }
    }
    init(_ defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let previous = defaults.integer(forKey: key)
        if (1...100).contains(previous) { saved = previous }
    }
    var testing: Bool { testEnd != nil }

    func nextCheck(for state: Status, at now: TimeInterval, failures: Int) -> TimeInterval? {
        if state == .testing, let end = testEnd { return max(0.05, end - now) }
        return Monitor.delay(state, failures: failures)
    }

    // Only take responsibility for a non-zero volume that we actually changed.
    private func mute(_ player: AudioPlayer) throws -> Bool {
        let v = try player.volume()
        guard v > 0 else { return false }
        saved = v  // retain the backup even if the write times out
        if try player.change(from: v, to: 0) { return true }
        saved = nil
        return false
    }

    func restore(_ player: AudioPlayer) throws {
        testEnd = nil
        guard let v = saved else { return }
        // A manual volume change always wins.
        if try player.change(from: 0, to: v), try player.volume() == 0 {
            throw NSError(domain: "QuietBar", code: -2)
        }
        saved = nil
    }

    func test(_ player: AudioPlayer, now: TimeInterval) throws -> Status {
        guard saved == nil, try player.playback() == .music else { return .needsMusic }
        guard try mute(player) else { return .needsVolume }
        testEnd = now + 2
        return .testing
    }

    func update(_ player: AudioPlayer, now: TimeInterval) throws -> Status {
        if let end = testEnd {
            if now < end { return .testing }
            if try player.volume() != 0 {
                testEnd = nil
                saved = nil
                return .changed
            }
            if try player.playback() == .ad {
                testEnd = nil
                return .muted(saved ?? 0)
            }
            try restore(player)
            return .restored
        }
        let state = try player.playback()
        if state != .unknown { unknownSince = nil }
        if saved != nil, try player.volume() != 0 {
            saved = nil
            override = true
        }
        switch state {
        case .idle:
            return saved == nil ? .idle : .pausedMuted
        case .unknown:
            // Tolerate transient metadata gaps between two ads, but never
            // leave an unidentified playable item muted indefinitely.
            if unknownSince == nil { unknownSince = now }
            if now - (unknownSince ?? now) >= 4 { try restore(player) }
            return saved == nil ? .pending : .gap
        case .ad:
            if override { return .manual }
            if saved == nil, try !mute(player) {
                override = true
                return .silent
            }
            return .muted(saved ?? 0)
        case .music:
            override = false
            try restore(player)
            return .playing
        }
    }
}
