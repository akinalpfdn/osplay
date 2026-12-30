import CoreGraphics

@testable import Osplay

@MainActor
final class FakeOnlineDisplays: OnlineDisplayReading {
    /// Numbers set by the test; a live display of `provider` not listed here gets a number of its own.
    var units: [CGDirectDisplayID: UInt32] = [:]
    var origins: [CGDirectDisplayID: CGPoint] = [:]
    private weak var provider: FakeVirtualDisplayProvider?

    init(provider: FakeVirtualDisplayProvider? = nil) {
        self.provider = provider
    }

    func unitNumbers() -> [CGDirectDisplayID: UInt32] {
        var all = units
        for handle in provider?.handles ?? [] where all[handle.displayID] == nil {
            all[handle.displayID] = 1000 + handle.displayID
        }
        return all
    }

    func origin(of displayID: CGDirectDisplayID) -> CGPoint? { origins[displayID] }
}
