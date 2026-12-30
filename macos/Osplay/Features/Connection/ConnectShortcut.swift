/// What the connect shortcut and connecting at launch do in the current state. The other computer
/// keeps sharing, so nobody has to touch it.
enum ConnectShortcut {
    enum Action: Equatable {
        /// Sharing, or roles are being swapped: the shortcut does nothing.
        case ignore
        /// Ends the viewer session; it does not come back by itself.
        case disconnect
        /// Starts viewing if needed and connects to this computer as soon as it shares; without
        /// one, viewing starts and the user picks.
        case view(LastHost?)
    }

    static func action(
        mode: ConnectionViewModel.Mode, isViewing: Bool, isSwapping: Bool, lastHost: LastHost?
    ) -> Action {
        guard !isSwapping, mode != .sharing else { return .ignore }
        if isViewing { return .disconnect }
        return .view(lastHost)
    }

    /// Connecting at launch needs the setting, a computer to go back to and nothing started yet.
    static func connectsAtLaunch(enabled: Bool, lastHost: LastHost?, mode: ConnectionViewModel.Mode) -> Bool {
        enabled && lastHost != nil && mode == .off
    }
}
