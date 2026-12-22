import Foundation

enum Status: Equatable {
    case ready, offline, checking, disabled, denied, failure(Int)
    case idle, pausedMuted, pending, gap, playing
    case manual, silent, muted(Int)
    case needsMusic, needsVolume, testing, restored, changed

    var isError: Bool {
        switch self {
        case .denied, .failure: return true
        default: return false
        }
    }
}

// A single one-shot timer backs up Spotify events. Never schedule a repeating
// timer while the client is closed. Use a deadline to coalesce event bursts
// without allowing a steady stream of notifications to postpone a probe.
enum Monitor {
    static func delay(_ status: Status, failures: Int = 0) -> TimeInterval? {
        switch status {
        case .offline, .disabled, .ready: return nil
        case .idle: return 15
        case .pausedMuted: return 3
        case .playing: return 5
        case .denied: return 30
        case .failure: return min(16, pow(2, Double(min(4, max(0, failures)))))
        case .muted, .silent, .manual, .gap, .pending: return 0.5
        case .testing: return 2
        case .changed, .needsMusic, .needsVolume, .restored: return 2.5
        case .checking: return 1
        }
    }

    static func shouldSchedule(current: TimeInterval?, next: TimeInterval) -> Bool {
        guard let current else { return true }
        return next < current
    }
}

// Some clients omit an event when a track ends. Use Spotify's desktop
// duration (milliseconds) and position (seconds) only as scheduling hints.
// Unavailable or implausible values leave the regular watchdog in charge.
struct TrackDeadline {
    private(set) var end: TimeInterval?

    mutating func invalidate() { end = nil }

    mutating func read(duration: Double, position: Double, now: TimeInterval) {
        let remaining = duration / 1000 - position
        guard duration >= 1000, remaining.isFinite, position >= 0, remaining >= 0 else {
            end = nil
            return
        }
        end = now + remaining
    }

    func delay(now: TimeInterval, maximum: TimeInterval) -> TimeInterval {
        guard let end, now < end + 1.5 else { return maximum }
        return min(maximum, max(0.25, end - now - 0.18))
    }
}
