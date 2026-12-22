import Foundation

final class Mock: AudioPlayer {
    var state = Playback.music
    var value = 47
    var writes = [Int]()
    var failAfterWrite = false
    func playback() throws -> Playback { state }
    func volume() throws -> Int { value }
    func change(from: Int, to: Int) throws -> Bool {
        if value != from { return false }
        writes.append(to)
        value = to
        if failAfterWrite { throw NSError(domain: "test", code: -1712) }
        return true
    }
}

@main
struct Tests {
    static func main() throws {
        let id = "test.quietbar." + UUID().uuidString
        let store = UserDefaults(suiteName: id)!
        defer { store.removePersistentDomain(forName: id) }
        var engine = Engine(store)
        let mock = Mock()
        var count = 0
        func expect(_ ok: Bool, _ msg: String) {
            precondition(ok, msg)
            count += 1
        }
        func play(_ state: Playback, _ now: Double = 0) throws {
            mock.state = state
            _ = try engine.update(mock, now: now)
        }
        expect(Playback.classify("spotify:ad:abc") == .ad, "ad")
        expect(Playback.classify("https://open.spotify.com/ad/id") == .ad, "Web ad")
        expect(Playback.classify("spotify:track:ad") == .music, "song")
        expect(Playback.classify("spotify:local:ad:title") == .music, "local")
        expect(Playback.classify("spotify:episode:1") == .music, "podcast")
        expect(Playback.classify("https://open.spotify.com/intl-de/track/xyz") == .music, "URL")
        expect(Playback.classify("") == .unknown, "missing")
        expect(Playback.classify("Advertisement") == .unknown, "ambiguous title")
        try play(.music)
        expect(mock.writes.isEmpty, "initial music")
        try play(.ad)
        try play(.ad)
        try play(.unknown, 1)
        try play(.idle, 2)
        try play(.ad, 3)
        expect(mock.writes == [0] && engine.saved == 47, "ad break")
        try play(.music)
        expect(mock.writes == [0,47] && engine.saved == nil, "restore once")
        mock.value = 0
        try play(.ad)
        try play(.music)
        expect(mock.value == 0 && mock.writes.count == 2, "initially muted")
        mock.value = 82
        try play(.ad)
        mock.value = 12
        try play(.ad)
        try play(.ad)
        try play(.music)
        expect(mock.value == 12 && engine.saved == nil, "manual override")
        try play(.ad)
        engine = Engine(store)
        expect(engine.saved == 12, "reload")
        try play(.music)
        expect(mock.value == 12, "recovery")
        try play(.ad)
        try play(.unknown, 10)
        try play(.unknown, 13)
        expect(mock.value == 0, "short gap")
        try play(.unknown, 14)
        expect(mock.value == 12, "unknown timeout")
        try play(.ad)
        try engine.restore(mock)
        expect(mock.value == 12, "disable")
        try play(.music)
        _ = try engine.test(mock, now: 15)
        try play(.music, 16)
        expect(mock.value == 0, "preview")
        try play(.music, 17)
        expect(mock.value == 12 && !engine.testing, "preview ended")
        mock.failAfterWrite = true
        do { try play(.ad); fatalError("missing timeout") } catch {}
        expect(engine.saved == 12, "backup on timeout")
        mock.failAfterWrite = false
        try play(.music)
        expect(mock.value == 12, "restore after timeout")
        expect(Monitor.delay(.offline) == nil, "no idle wakeups without Spotify")
        expect(Monitor.delay(.disabled) == nil, "no idle wakeups when paused")
        expect(Monitor.delay(.ready) == nil, "no automation before consent")
        expect(Monitor.delay(.idle) == 15, "idle watchdog")
        expect(Monitor.delay(.playing) == 5, "music watchdog")
        expect(Monitor.delay(.muted(72)) == 0.5, "quick restore")
        expect(Monitor.delay(.failure(1), failures: 200) == 16, "retry cap")
        expect(Monitor.delay(.denied) == 30, "permission retry")
        expect(Monitor.shouldSchedule(current: 8, next: 3), "event replaces watchdog")
        expect(!Monitor.shouldSchedule(current: 4, next: 4.1), "coalesce events")
        expect(Monitor.shouldSchedule(current: nil, next: 2), "first event")
        let cn = Copy("zh-Hans-CN"), en = Copy("en-US")
        expect(cn.connect == "连接 Spotify" && en.connect == "Connect to Spotify", "onboarding")
        expect(Copy("de").connect == en.connect, "English fallback")
        let statuses: [Status] = [.ready, .checking, .denied, .failure(-1712), .offline,
            .disabled, .idle, .pausedMuted, .pending, .gap, .playing, .manual, .silent,
            .muted(23), .needsMusic, .needsVolume, .testing, .restored, .changed]
        for status in statuses {
            expect(cn.label(status) != en.label(status), "translation \(status)")
        }
        try play(.music)
        _ = try engine.test(mock, now: 40)
        expect(engine.nextCheck(for: .testing, at: 41.5, failures: 0) == 0.5, "test deadline")
        try play(.ad, 42)
        expect(mock.value == 0 && engine.saved == 12, "ad interrupts test")
        try play(.music, 43)
        expect(mock.value == 12, "restore after interrupted test")
        _ = try engine.test(mock, now: 50)
        mock.value = 39
        try play(.music, 52)
        expect(mock.value == 39 && engine.saved == nil, "manual change during test")
        mock.value = 0
        try play(.ad)
        mock.value = 35
        try play(.ad)
        expect(mock.value == 35, "manual unmute for an initially silent ad")
        var track = TrackDeadline()
        track.read(duration: 120000, position: 118, now: 40)
        expect(track.end == 42, "estimate from ms and seconds")
        expect(track.delay(now: 41, maximum: 5) < 1, "probe near end")
        expect(track.delay(now: 42, maximum: 5) == 0.25, "bounded transition probes")
        expect(track.delay(now: 54, maximum: 5) == 5, "expire timing hint")
        track.read(duration: 200000, position: 1, now: 100)
        expect(track.delay(now: 100, maximum: 5) == 5, "watchdog even for long tracks")
        track.invalidate()
        expect(track.end == nil, "invalidate on event")
        track.read(duration: -10, position: 0, now: 60)
        expect(track.end == nil, "ignore invalid metadata")
        expect(Login.action(.enabled) == .unregister, "disable login")
        expect(Login.action(.notRegistered) == .register, "enable login")
        expect(Login.action(.requiresApproval) == .review, "respect user approval")

        expect(AppLanguage.load(from: store) == .system, "default follows system")
        expect(AppLanguage.system.copy(system: "zh-Hans-CN").chinese, "system Chinese")
        expect(!AppLanguage.system.copy(system: "en-US").chinese, "system English")
        AppLanguage.english.save(to: store)
        expect(AppLanguage.load(from: store) == .english, "remember English")
        expect(!AppLanguage.load(from: store).copy(system: "zh-Hans").chinese, "English override")
        AppLanguage.chinese.save(to: store)
        expect(AppLanguage.load(from: store) == .chinese, "remember Chinese")
        expect(AppLanguage.load(from: store).copy(system: "en").chinese, "Chinese override")
        expect(AppLanguage.english.name(in: cn) == "English", "native English label")
        expect(AppLanguage.chinese.name(in: en) == "简体中文", "native Chinese label")
        AppLanguage.system.save(to: store)
        expect(store.object(forKey: AppLanguage.key) == nil, "clear override")
        store.set("invalid", forKey: AppLanguage.key)
        expect(AppLanguage.load(from: store) == .system, "invalid preference fallback")
        print("Passed \(count) checks")
    }
}
