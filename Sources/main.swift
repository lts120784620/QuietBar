import SwiftUI
import ServiceManagement

final class QuietBar: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var t: Copy { model.language.copy() }
    let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    let model = PanelState()
    private let spotify = Spotify()
    private let engine = Engine()
    private let menu = NSMenu()
    private var item: NSStatusItem!
    private var window: NSWindow?
    private var busy = false
    private var failures = 0
    private var timer: Timer?
    private var track = TrackDeadline()
    private var timingProbeAt: TimeInterval = 0
    private var deadline: TimeInterval?
    private var now: TimeInterval { ProcessInfo.processInfo.systemUptime }
    private var started = UserDefaults.standard.bool(forKey: "didConnect")
    private var statusItem = NSMenuItem()
    private var toggleItem = NSMenuItem()
    private var testItem = NSMenuItem()
    private var loginItem = NSMenuItem()
    private var checkItem = NSMenuItem()
    private var setupItem = NSMenuItem()
    private var settingsItem = NSMenuItem()
    private var quitItem = NSMenuItem()
    private var languageItem = NSMenuItem()
    private let languages = NSMenu()

    func applicationDidFinishLaunching(_ notification: Notification) {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        model.action = { [weak self] action in self?.act(action) }
        let validating = CommandLine.arguments.contains("--validate")
        model.selectLanguage = { [weak self] choice in
            guard let self else { return }
            if !validating { choice.save() }
            self.model.language = choice
            self.updateLanguage()
        }
        buildMenu()
        if validating {
            do {
                try Spotify().validate()
                show(.ready)
                precondition(item.button?.image != nil && menu.items.count >= 10)
                precondition(!version.isEmpty)
                let original = model.language
                show(.muted(65))
                for choice in [AppLanguage.english, .chinese, .system, original] {
                    model.selectLanguage(choice)
                    let expected = choice.copy()
                    precondition(model.language == choice && setupItem.title == expected.setup)
                    precondition(testItem.title == expected.test && quitItem.title == expected.quit)
                    precondition(statusItem.title == expected.label(.muted(65)))
                    precondition(item.button?.toolTip == "QuietBar · " + statusItem.title)
                    precondition(languages.items.filter { $0.state == .on }.count == 1)
                    precondition(languages.items.first { $0.state == .on }?.representedObject as? String == choice.rawValue)
                }
                show(.ready)
                print("Live language switch and menu checkmarks OK")
                print("QuietBar \(version) · \(t.connect) · menu and scripts OK")
                if let path = ProcessInfo.processInfo.environment["QUIETBAR_PREVIEWS"] {
                    try previews(at: URL(fileURLWithPath: path), version: version)
                }
                NSStatusBar.system.removeStatusItem(item)
                exit(0)
            } catch { print(error); exit(1) }
        }
        DistributedNotificationCenter.default().addObserver(self, selector: #selector(changed(_:)),
            name: Notification.Name("com.spotify.client.PlaybackStateChanged"), object: nil)
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification,
                     NSWorkspace.didWakeNotification] {
            center.addObserver(self, selector: #selector(workspace(_:)), name: name, object: nil)
        }
        refreshLogin()
        if started { poll() } else { show(.ready); present() }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        present()
        return true
    }

    @objc private func present() {
        refreshLogin()
        if window == nil {
            let host = NSHostingController(rootView: Setup(model: model, version: version))
            host.sizingOptions = [.preferredContentSize, .intrinsicContentSize]
            let panel = NSWindow(contentViewController: host)
            panel.title = "QuietBar"
            panel.styleMask = [.titled, .closable, .miniaturizable]
            panel.isReleasedWhenClosed = false
            panel.setContentSize(host.view.fittingSize)
            panel.center()
            window = panel
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    private func buildMenu() {
        menu.delegate = self
        menu.autoenablesItems = false
        func add(_ title: String, _ action: Selector? = nil, _ key: String = "") -> NSMenuItem {
            let entry = menu.addItem(withTitle: title, action: action, keyEquivalent: key)
            entry.target = self
            entry.isEnabled = action != nil
            return entry
        }
        _ = add("QuietBar   v" + version)
        statusItem = add("")
        menu.addItem(.separator())
        toggleItem = add(t.pause, #selector(toggle))
        testItem = add(t.test, #selector(test))
        checkItem = add(t.retry, #selector(connect))
        menu.addItem(.separator())
        loginItem = add(t.login, #selector(login))
        languageItem = add(t.language)
        languageItem.isEnabled = true
        languageItem.submenu = languages
        for choice in AppLanguage.allCases {
            let entry = languages.addItem(withTitle: choice.name(in: t), action: #selector(pickLanguage(_:)), keyEquivalent: "")
            entry.representedObject = choice.rawValue
            entry.target = self
            entry.state = choice == model.language ? .on : .off
        }
        setupItem = add(t.setup, #selector(present), ",")
        settingsItem = add(t.permission + "…", #selector(settings))
        menu.addItem(.separator())
        quitItem = add(t.quit, #selector(quit), "q")
        item.menu = menu
    }

    @objc private func pickLanguage(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let choice = AppLanguage(rawValue: raw) else { return }
        model.selectLanguage(choice)
    }

    // Update the existing menu in place without restarting the playback engine.
    private func updateLanguage() {
        testItem.title = t.test
        setupItem.title = t.setup
        settingsItem.title = t.permission + "…"
        quitItem.title = t.quit
        languageItem.title = t.language
        loginItem.title = model.approval ? t.approval + "…" : t.login
        for (entry, choice) in zip(languages.items, AppLanguage.allCases) {
            entry.title = choice.name(in: t)
            entry.state = choice == model.language ? .on : .off
        }
        show(model.status)
        // Different line lengths can change the height of a non-resizable panel.
        DispatchQueue.main.async { [weak self] in
            guard let panel = self?.window, let view = panel.contentView else { return }
            view.layoutSubtreeIfNeeded()
            panel.setContentSize(view.fittingSize)
        }
    }

    func menuWillOpen(_ menu: NSMenu) { refreshLogin() }
    func applicationDidBecomeActive(_ notification: Notification) {
        guard item != nil else { return }
        refreshLogin()
        if model.status == .denied { wake(0.15) }
    }

    private func refreshLogin() {
        let state = SMAppService.mainApp.status
        model.login = state == .enabled
        model.approval = state == .requiresApproval
        loginItem.state = model.approval ? .mixed : (model.login ? .on : .off)
        loginItem.title = model.approval ? t.approval + "…" : t.login
    }

    @objc private func login() {
        let service = SMAppService.mainApp
        model.loginError = false
        do {
            switch Login.action(service.status) {
            case .unregister: try service.unregister()
            case .review: SMAppService.openSystemSettingsLoginItems()
            case .register: try service.register()
            }
        } catch {
            model.loginError = true
            present()
        }
        refreshLogin()
    }

    private func act(_ action: PanelAction) {
        switch action {
        case .login: login()
        case .review: SMAppService.openSystemSettingsLoginItems()
        case .test: test()
        case .settings: settings()
        case .connect: connect()
        case .close: window?.close()
        case .toggle: toggle()
        }
    }

    private func show(_ state: Status) {
        if model.status != state { model.status = state }
        let symbol = state.isError ? "exclamationmark.triangle" :
            (engine.saved != nil ? "speaker.slash.fill" : (model.enabled ? "music.note.list" : "pause.circle"))
        let text = t.label(state)
        if let button = item.button {
            if button.toolTip != "QuietBar · " + text {
                button.image = NSImage(systemSymbolName: symbol, accessibilityDescription: "QuietBar")
                button.image?.isTemplate = true
                button.toolTip = "QuietBar · " + text
            }
        }
        statusItem.title = text
        toggleItem.title = model.enabled ? t.pause : t.resume
        toggleItem.isEnabled = started
        checkItem.title = started ? t.retry : t.connect
        checkItem.isEnabled = model.enabled
        let canTest = started && model.enabled && !state.isError && state != .offline &&
            state != .checking && engine.saved == nil
        if canTest != model.canTest { model.canTest = canTest }
        testItem.isEnabled = canTest
    }

    @objc private func workspace(_ note: Notification) {
        let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
        guard note.name == NSWorkspace.didWakeNotification || app?.bundleIdentifier == "com.spotify.client" else { return }
        track.invalidate()
        timingProbeAt = 0
        wake(0.25)
    }

    @objc private func changed(_ note: Notification) {
        // A notification may come from another process. Never use its payload to set volume.
        DispatchQueue.main.async { [weak self] in
            guard let self, self.model.status != .denied, !self.engine.testing else { return }
            self.track.invalidate()
            self.timingProbeAt = 0
            self.wake(0.08)
        }
    }

    private func cancel() {
        timer?.invalidate()
        timer = nil
        deadline = nil
    }

    private func wake(_ seconds: TimeInterval) {
        guard started, model.enabled || engine.saved != nil else { return }
        let next = now + seconds
        guard Monitor.shouldSchedule(current: deadline, next: next) else { return }
        cancel()
        deadline = next
        let timer = Timer(timeInterval: seconds, repeats: false) { [weak self] _ in
            self?.cancel()
            self?.poll()
        }
        timer.tolerance = min(seconds * 0.08, 0.3)
        self.timer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func poll(testing: Bool = false) {
        guard started, !busy else { return }
        cancel()
        guard model.enabled || engine.saved != nil else { show(.disabled); return }
        guard Spotify.running else {
            show(.offline)
            if Spotify.launching { wake(1) }
            return
        }
        busy = true
        defer { busy = false }
        let result: Status
        do {
            if !model.enabled {
                try engine.restore(spotify)
                result = .disabled
            } else if testing {
                result = try engine.test(spotify, now: now)
            } else {
                result = try engine.update(spotify, now: now)
            }
            failures = 0
        } catch {
            failures = min(failures + 1, 4)
            let code = (error as NSError).code
            result = [-1743, -1744].contains(code) ? .denied : .failure(code)
        }
        show(result)
        if result == .playing {
            if now >= timingProbeAt || (track.end.map { now > $0 + 1.5 } ?? false) {
                track = spotify.predictEnd(now: now)
                timingProbeAt = now + 25
            }
        } else {
            track.invalidate()
            timingProbeAt = 0
        }
        if let delay = engine.nextCheck(for: result, at: now, failures: failures) {
            wake(track.delay(now: now, maximum: delay))
        }
    }

    @objc private func connect() {
        guard !busy else { return }
        started = true
        UserDefaults.standard.set(true, forKey: "didConnect")
        show(.checking)
        if !Spotify.running, !Spotify.launching {
            guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.spotify.client") else {
                show(.offline)
                let alert = NSAlert()
                alert.messageText = t("Install Spotify for Mac first", "请先安装 Mac 版 Spotify")
                alert.addButton(withTitle: t("OK", "好"))
                alert.runModal()
                return
            }
            NSWorkspace.shared.openApplication(at: url, configuration: .init()) { [weak self] _, _ in
                DispatchQueue.main.async { self?.poll() }
            }
        } else { poll() }
    }

    @objc private func toggle() {
        guard !busy else { return }
        model.enabled.toggle()
        poll()
    }
    @objc private func test() { if model.canTest { poll(testing: true) } }
    @objc private func settings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Automation")!)
    }
    @objc private func quit() { if !busy { NSApp.terminate(nil) } }
    func applicationWillTerminate(_ notification: Notification) {
        cancel()
        DistributedNotificationCenter.default().removeObserver(self)
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        if engine.saved != nil && Spotify.running { try? engine.restore(spotify) }
    }
}

let app = NSApplication.shared
let delegate = QuietBar()
app.setActivationPolicy(.accessory)
app.delegate = delegate
app.run()
