import Foundation

enum AppLanguage: String, CaseIterable {
    case system, chinese = "zh-Hans", english = "en"

    static let key = "interfaceLanguage"

    static func load(from defaults: UserDefaults = .standard) -> Self {
        defaults.string(forKey: key).flatMap(Self.init(rawValue:)) ?? .system
    }

    func save(to defaults: UserDefaults = .standard) {
        if self == .system { defaults.removeObject(forKey: Self.key) }
        else { defaults.set(rawValue, forKey: Self.key) }
    }

    func copy(system: String = Bundle.main.preferredLocalizations.first ?? "en") -> Copy {
        Copy(self == .system ? system : rawValue)
    }

    func name(in t: Copy) -> String {
        switch self {
        case .system: return t("System", "跟随系统")
        case .chinese: return "简体中文"
        case .english: return "English"
        }
    }
}

struct Copy {
    let chinese: Bool
    init(_ language: String = Bundle.main.preferredLocalizations.first ?? "en") {
        chinese = language.lowercased().hasPrefix("zh")
    }

    func callAsFunction(_ en: String, _ zh: String) -> String { chinese ? zh : en }

    var language: String { self("Language", "语言") }
    var login: String { self("Launch at login", "登录时启动") }
    var setup: String { self("Setup & settings…", "引导与设置…") }
    var test: String { self("Test mute for 2 seconds", "测试静音 2 秒") }
    var permission: String { self("Open Automation settings", "打开自动化设置") }
    var approval: String { self("Review in Login Items", "前往登录项批准") }
    var connect: String { self("Connect to Spotify", "连接 Spotify") }
    var retry: String { self("Check again", "重新检查") }
    var pause: String { self("Pause and restore volume", "暂停并恢复音量") }
    var resume: String { self("Enable automatic muting", "启用自动静音") }
    var quit: String { self("Quit QuietBar", "退出 QuietBar") }

    func label(_ state: Status) -> String {
        switch state {
        case .ready: return self("Ready to connect", "等待连接")
        case .checking: return self("Checking Spotify…", "正在检查 Spotify…")
        case .denied: return self("Allow control of Spotify", "请允许控制 Spotify")
        case .failure(let n): return self("Spotify did not respond (\(n))", "Spotify 暂无响应（\(n)）")
        case .offline: return self("Waiting for Spotify", "等待 Spotify 启动")
        case .disabled: return self("Auto mute paused", "自动静音已暂停")
        case .idle: return self("Waiting for playback", "等待播放")
        case .pausedMuted: return self("Paused · still muted", "播放暂停 · 保持静音")
        case .pending: return self("Waiting for track info", "等待曲目信息")
        case .gap: return self("Between tracks · muted", "切换中 · 保持静音")
        case .playing: return self("Music playing", "正在播放音乐")
        case .manual: return self("Ad · keeping your volume", "广告中 · 保留手动音量")
        case .silent: return self("Ad · already silent", "广告中 · 已经静音")
        case .muted(let v): return self("Ad muted · previous volume \(v)%", "广告已静音 · 原音量 \(v)%")
        case .needsMusic: return self("Play a song first", "请先播放一首歌")
        case .needsVolume: return self("Turn up Spotify first", "请先调高 Spotify 音量")
        case .testing: return self("Testing · muted for 2 seconds", "测试中 · 静音 2 秒")
        case .restored: return self("Test complete · volume restored", "测试完成 · 音量已恢复")
        case .changed: return self("Test complete · volume changed", "测试完成 · 音量已变化")
        }
    }
}
