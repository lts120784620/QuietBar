import SwiftUI

final class PanelState: ObservableObject {
    @Published var language = AppLanguage.load()
    var selectLanguage: (AppLanguage) -> Void = { _ in }
    @Published var status = Status.ready
    @Published var login = false
    @Published var approval = false
    @Published var loginError = false
    @Published var canTest = false
    @Published var enabled = true
    var action: (PanelAction) -> Void = { _ in }
}

enum PanelAction { case connect, login, review, settings, test, close, toggle }

struct Setup: View {
    @ObservedObject var model: PanelState
    private var t: Copy { model.language.copy() }
    let version: String
    @Environment(\.colorScheme) private var scheme
    private var accent: Color {
        scheme == .dark ? Color(red: 0.42, green: 0.94, blue: 0.77) :
                          Color(red: 0.02, green: 0.39, blue: 0.32)
    }
    private var actionTitle: String {
        if !model.enabled { return t.resume }
        switch model.status {
        case .ready: return t.connect
        case .offline: return t("Open Spotify", "打开 Spotify")
        case .denied: return t.permission
        case .failure: return t.retry
        case .checking: return t.label(.checking)
        default: return t("Done", "完成")
        }
    }
    private var primary: PanelAction {
        if !model.enabled { return .toggle }
        switch model.status {
        case .ready, .offline, .failure, .checking: return .connect
        case .denied: return .settings
        default: return .close
        }
    }

    private var header: some View {
        ZStack(alignment: .leading) {
            LinearGradient(colors: [Color(red: 0.05, green: 0.12, blue: 0.17),
                                    Color(red: 0.08, green: 0.25, blue: 0.27)],
                           startPoint: .leading, endPoint: .trailing)
            HStack(spacing: 4) {
                ForEach(0..<24, id: \.self) { i in
                    Capsule()
                        .fill(Color(red: 0.48, green: 0.99, blue: 0.81))
                        .frame(width: 4, height: height(i))
                        .opacity(0.55 + Double(i % 6) * 0.075)
                }
            }.frame(maxWidth: .infinity, alignment: .trailing).padding(.trailing, 26)
             .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 7) {
                Text("QuietBar").font(.system(size: 32, weight: .bold, design: .rounded))
                Text(t("Automatic mute for Spotify", "为 Spotify 自动静音广告"))
                    .font(.system(size: 13, weight: .medium)).opacity(0.82)
            }.foregroundColor(.white).padding(.leading, 28)
        }.frame(height: 112)
    }

    private func height(_ i: Int) -> CGFloat {
        let levels: [CGFloat] = [6, 14, 25, 12, 30, 51, 33, 19, 37, 66, 49, 29, 50, 32, 25, 15, 20, 12, 7, 4, 4, 4, 4, 4]
        return isMuted ? 4 : levels[i]
    }
    private var isMuted: Bool {
        switch model.status {
        case .muted, .pausedMuted, .testing, .gap, .silent: return true
        default: return false
        }
    }
    private func row(_ icon: String, _ title: String, _ body: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon).font(.system(size: 17, weight: .medium))
                .foregroundColor(accent).frame(width: 24, height: 21)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.system(size: 14, weight: .semibold))
                Text(body).font(.system(size: 13)).foregroundColor(.secondary)
                    .lineSpacing(2).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            VStack(alignment: .leading, spacing: 19) {
                HStack(spacing: 9) {
                    Image(systemName: model.status.isError ? "exclamationmark.triangle.fill" :
                          (isMuted ? "speaker.slash.fill" : "waveform"))
                        .foregroundColor(model.status.isError ? .orange : accent)
                    Text(t.label(model.status)).font(.system(size: 13, weight: .semibold))
                    Spacer()
                    Button(model.status == .denied ? t.retry : t.test) {
                        model.action(model.status == .denied ? .connect : .test)
                    }.disabled(!model.canTest && model.status != .denied)
                }.frame(height: 30)
                Divider()
                row("slider.horizontal.3", t("Allow Spotify control", "允许控制 Spotify"),
                    t("Choose Allow when macOS asks. QuietBar mutes only Spotify during ads and restores the previous volume when music returns.",
                      "macOS 询问时请选择「允许」。广告期间只将 Spotify 静音，音乐继续时恢复原音量。"))
                row("music.note.list", t("Find QuietBar in the menu bar", "在菜单栏找到 QuietBar"),
                    t("Look for the music notes at the top of your screen. Closing this window keeps QuietBar running.",
                      "点击屏幕顶部的音符图标可暂停或退出。关闭此窗口后，QuietBar 仍会在后台运行。"))
                Divider()
                HStack {
                    Label(t.language, systemImage: "globe").font(.system(size: 13, weight: .medium))
                    Spacer()
                    Picker(t.language, selection: Binding(
                        get: { model.language },
                        set: { model.selectLanguage($0) }
                    )) {
                        ForEach(AppLanguage.allCases, id: \.self) { option in
                            Text(verbatim: option.name(in: t)).tag(option)
                        }
                    }
                    .labelsHidden().pickerStyle(.segmented).frame(width: 275)
                    .accessibilityLabel(t.language)
                }
                HStack {
                    Label(t.login, systemImage: "power").font(.system(size: 13, weight: .medium))
                    Spacer()
                    if model.approval {
                        Button(t.approval) { model.action(.review) }
                    }
                    Toggle(t.login, isOn: Binding(get: { model.login }, set: { _ in model.action(.login) }))
                        .labelsHidden().toggleStyle(.switch).controlSize(.small)
                }
                if model.loginError {
                    Text(t("Move QuietBar to Applications, then try again or check Login Items.",
                           "请把 QuietBar 移到「应用程序」后重试，或检查系统登录项。"))
                        .foregroundColor(.orange).font(.caption).fixedSize(horizontal: false, vertical: true)
                }
                HStack {
                    Text("v" + version).font(.caption).foregroundColor(.secondary)
                    Spacer()
                    if primary != .close {
                        Button(t("Later", "稍后")) { model.action(.close) }
                    }
                    Button(actionTitle) { model.action(primary) }
                        .buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
                        .disabled(model.status == .checking)
                }.controlSize(.large)
            }.padding(.horizontal, 28).padding(.top, 17).padding(.bottom, 24)
        }
        .frame(width: 484).fixedSize().background(Color(nsColor: .windowBackgroundColor))
        .tint(Color(red: 0.025, green: 0.44, blue: 0.36))
    }
}
