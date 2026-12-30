import Testing

@testable import Osplay

@Suite("Connect shortcut")
struct ConnectShortcutTests {
    private let host = LastHost(deviceID: "a1b2", name: "Studio PC")

    @Test("should disconnect when this Mac views a computer")
    func disconnectsWhileViewing() {
        let action = ConnectShortcut.action(mode: .viewing, isViewing: true, isSwapping: false, lastHost: host)
        #expect(action == .disconnect)
    }

    @Test("should view the last computer when this Mac views nothing")
    func viewsLastHostWhenIdle() {
        #expect(
            ConnectShortcut.action(mode: .viewing, isViewing: false, isSwapping: false, lastHost: host) == .view(host))
        #expect(ConnectShortcut.action(mode: .off, isViewing: false, isSwapping: false, lastHost: host) == .view(host))
    }

    @Test("should start viewing without a computer when none was viewed yet")
    func startsViewingWithoutLastHost() {
        #expect(ConnectShortcut.action(mode: .off, isViewing: false, isSwapping: false, lastHost: nil) == .view(nil))
    }

    @Test("should do nothing while this Mac shares or the roles are being swapped")
    func ignoresWhileSharingOrSwapping() {
        #expect(
            ConnectShortcut.action(mode: .sharing, isViewing: false, isSwapping: false, lastHost: host) == .ignore)
        #expect(ConnectShortcut.action(mode: .viewing, isViewing: true, isSwapping: true, lastHost: host) == .ignore)
    }

    @Test("should connect at launch only with the setting on, a last computer and nothing started")
    func connectsAtLaunchOnlyWhenEverythingHolds() {
        #expect(ConnectShortcut.connectsAtLaunch(enabled: true, lastHost: host, mode: .off))
        #expect(!ConnectShortcut.connectsAtLaunch(enabled: false, lastHost: host, mode: .off))
        #expect(!ConnectShortcut.connectsAtLaunch(enabled: true, lastHost: nil, mode: .off))
        #expect(!ConnectShortcut.connectsAtLaunch(enabled: true, lastHost: host, mode: .sharing))
    }
}
