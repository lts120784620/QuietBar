import AppKit

// Only use the desktop client's public scripting dictionary. No Accessibility,
// audio recording, shell processes, account tokens, or system volume controls.
final class Spotify: AudioPlayer {
    static var launching: Bool {
        NSRunningApplication.runningApplications(withBundleIdentifier: "com.spotify.client")
            .contains { !$0.isTerminated && !$0.isFinishedLaunching }
    }

    static var running: Bool {
        NSRunningApplication.runningApplications(withBundleIdentifier: "com.spotify.client")
            .contains { !$0.isTerminated && $0.isFinishedLaunching }
    }

    private static func script(_ body: String) -> NSAppleScript {
        NSAppleScript(source: """
        if application id "com.spotify.client" is not running then return "offline"
        with timeout of 2 seconds
            tell application id "com.spotify.client"
                \(body)
            end tell
        end timeout
        """)!
    }

    private let current = script("""
        if player state is not playing then return "idle"
        set currentURI to ""
        try
            set currentURI to spotify url of current track
        end try
        if currentURI is missing value or currentURI is "" then
            try
                set currentURI to id of current track
            end try
        end if
        if currentURI is missing value then return ""
        return currentURI as text
        """)
    private let timing = script("return {duration of current track, player position}")
    private let read = script("return (sound volume) as text")
    private func write(_ from: Int, _ to: Int) -> NSAppleScript {
        Self.script("""
            if sound volume is not \(from) then return "changed"
            set sound volume to \(to)
            return "ok"
            """)
    }

    private func failure(_ info: NSDictionary?) -> NSError {
        NSError(domain: "QuietBar", code: info?[NSAppleScript.errorNumber] as? Int ?? -1,
                userInfo: [NSLocalizedDescriptionKey: info?[NSAppleScript.errorMessage] as? String ?? "Spotify read failed"])
    }

    func validate() throws {
        for script in [current, timing, read, write(30, 0), write(0, 30)] {
            var error: NSDictionary?
            if !script.compileAndReturnError(&error) { throw failure(error) }
        }
    }

    private func run(_ script: NSAppleScript) throws -> String {
        var error: NSDictionary?
        let result = script.executeAndReturnError(&error)
        guard error == nil, let string = result.stringValue, string != "offline" else { throw failure(error) }
        return string
    }

    func predictEnd(now: TimeInterval) -> TrackDeadline {
        var error: NSDictionary?
        let result = timing.executeAndReturnError(&error)
        var prediction = TrackDeadline()
        if error == nil, result.numberOfItems == 2,
           let duration = result.atIndex(1), let position = result.atIndex(2) {
            prediction.read(duration: duration.doubleValue, position: position.doubleValue, now: now)
        }
        return prediction
    }

    func playback() throws -> Playback {
        let uri = try run(current)
        return uri == "idle" ? .idle : .classify(uri)
    }

    func volume() throws -> Int {
        guard let value = Int(try run(read)), (0...100).contains(value) else { throw failure(nil) }
        return value
    }

    func change(from: Int, to: Int) throws -> Bool {
        guard (0...100).contains(from), (0...100).contains(to) else { throw failure(nil) }
        return try run(write(from, to)) == "ok"
    }
}
