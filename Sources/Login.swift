import ServiceManagement

// Read the OS on each interaction. A stored Boolean could disagree with
// Login Items after the user changes approval outside QuietBar.
enum Login {
    enum Action { case register, unregister, review }

    static func action(_ status: SMAppService.Status) -> Action {
        switch status {
        case .enabled: return .unregister
        case .requiresApproval: return .review
        default: return .register
        }
    }
}
