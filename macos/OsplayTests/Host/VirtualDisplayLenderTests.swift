import CoreBridge
import Foundation
import Testing

@testable import Osplay

@MainActor
@Suite("Virtual display lender")
struct VirtualDisplayLenderTests {
    private func monitor(id: UInt8, scalePercent: Int) -> MonitorDescription {
        MonitorDescription(
            id: id, widthPixels: 2560, heightPixels: 1440, refreshMillihertz: 60_000, physicalWidthMillimeters: 598,
            physicalHeightMillimeters: 336, scalePercent: scalePercent, name: "Monitor \(id)")
    }

    @Test("Each session returns only the displays it lent; other viewers keep theirs")
    func lendersShareTheProvider() async throws {
        let provider = FakeVirtualDisplayProvider()
        let first = VirtualDisplayLender(
            provider: provider, online: FakeOnlineDisplays(provider: provider), arrange: { _ in })
        let second = VirtualDisplayLender(
            provider: provider, online: FakeOnlineDisplays(provider: provider), arrange: { _ in })

        let firstDisplays = try await first.lend(
            [monitor(id: 0, scalePercent: 100), monitor(id: 1, scalePercent: 100)], peerID: Data("pc".utf8),
            hiDPI: .automatic, arrangement: [])
        let secondDisplays = try await second.lend(
            [monitor(id: 0, scalePercent: 100)], peerID: Data("mac".utf8), hiDPI: .automatic, arrangement: [])
        #expect(provider.handles.count == 3, "a new viewer leaves the others' displays alone")

        second.returnAll()
        #expect(provider.handles.map(\.displayID) == firstDisplays.map(\.displayID))
        second.returnDisplay(firstDisplays[0].displayID)
        #expect(provider.handles.count == 2, "a display lent by another session is not this one's to return")
        first.returnDisplay(firstDisplays[1].displayID)
        #expect(provider.handles.map(\.displayID) == [firstDisplays[0].displayID])
        #expect(!secondDisplays.isEmpty)
    }

    @Test("A monitor at 100% starts at full size, a high-density one in crisp HiDPI")
    func initialResolutionFollowsTheViewersScaling() async throws {
        let provider = FakeVirtualDisplayProvider()
        let lender = VirtualDisplayLender(
            provider: provider, online: FakeOnlineDisplays(provider: provider), arrange: { _ in })

        _ = try await lender.lend(
            [monitor(id: 0, scalePercent: 100), monitor(id: 1, scalePercent: 200)], peerID: Data("peer".utf8),
            hiDPI: .automatic, arrangement: [])

        let full = DisplaySize(width: 2560, height: 1440)
        #expect(provider.handles[0].activated.map(\.points) == [full])
        #expect(provider.handles[0].activated.map(\.pixels) == [full])
        #expect(provider.handles[1].activated.map(\.points) == [DisplaySize(width: 1280, height: 720)])
        #expect(provider.handles[1].activated.map(\.pixels) == [full])
    }

    @Test("A monitor of unknown size (a TV) gets a display sized from its pixels and scale")
    func unknownSizeIsDerivedFromPixels() async throws {
        let provider = FakeVirtualDisplayProvider()
        let lender = VirtualDisplayLender(
            provider: provider, online: FakeOnlineDisplays(provider: provider), arrange: { _ in })
        let tv = MonitorDescription(
            id: 0, widthPixels: 3840, heightPixels: 2160, refreshMillihertz: 60_000, physicalWidthMillimeters: 0,
            physicalHeightMillimeters: 0, scalePercent: 200, name: "TV")

        _ = try await lender.lend([tv], peerID: Data("peer".utf8), hiDPI: .automatic, arrangement: [])

        // 192 dpi at 200%: 3840 px is 508 mm.
        #expect(provider.createdConfigurations.map(\.physicalSizeMillimeters) == [CGSize(width: 508, height: 286)])
        #expect(provider.handles[0].activated.map(\.points) == [DisplaySize(width: 1920, height: 1080)])
        #expect(provider.handles[0].activated.map(\.pixels) == [DisplaySize(width: 3840, height: 2160)])
    }

    @Test("The user's choice for a viewer overrides its scaling")
    func choiceOverridesScaling() async throws {
        let provider = FakeVirtualDisplayProvider()
        let lender = VirtualDisplayLender(
            provider: provider, online: FakeOnlineDisplays(provider: provider), arrange: { _ in })

        _ = try await lender.lend(
            [monitor(id: 0, scalePercent: 100)], peerID: Data("peer".utf8), hiDPI: .always, arrangement: [])

        #expect(provider.handles[0].activated.map(\.points) == [DisplaySize(width: 1280, height: 720)])
    }

    @Test("Sharp text, more space starts a 1080p monitor at 1440×810 rendered at 2880×1620")
    func scaledChoiceStartsAtThreeQuarters() async throws {
        let provider = FakeVirtualDisplayProvider()
        let lender = VirtualDisplayLender(
            provider: provider, online: FakeOnlineDisplays(provider: provider), arrange: { _ in })
        let monitor = MonitorDescription(
            id: 0, widthPixels: 1920, heightPixels: 1080, refreshMillihertz: 60_000, physicalWidthMillimeters: 527,
            physicalHeightMillimeters: 296, scalePercent: 100, name: "Monitor")

        _ = try await lender.lend([monitor], peerID: Data("peer".utf8), hiDPI: .scaled, arrangement: [])

        #expect(provider.handles[0].activated.map(\.points) == [DisplaySize(width: 1440, height: 810)])
        #expect(provider.handles[0].activated.map(\.pixels) == [DisplaySize(width: 2880, height: 1620)])
    }

    @Test("Without the scaled mode a display falls back to the native one")
    func scaledFallsBackToNative() async throws {
        let provider = FakeVirtualDisplayProvider()
        provider.hidesHiDPIModes = true
        let lender = VirtualDisplayLender(
            provider: provider, online: FakeOnlineDisplays(provider: provider), arrange: { _ in })

        _ = try await lender.lend(
            [monitor(id: 0, scalePercent: 100)], peerID: Data("peer".utf8), hiDPI: .scaled, arrangement: [])

        #expect(provider.handles[0].activated.map(\.pixels) == [DisplaySize(width: 2560, height: 1440)])
    }

    @Test("A MacBook panel at More Space starts in its crisp mode (3420×2214 looks like 1710×1107)")
    func oddHalfSizeStartsCrisp() async throws {
        let provider = FakeVirtualDisplayProvider()
        let lender = VirtualDisplayLender(
            provider: provider, online: FakeOnlineDisplays(provider: provider), arrange: { _ in })
        let panel = MonitorDescription(
            id: 0, widthPixels: 3420, heightPixels: 2214, refreshMillihertz: 60_000, physicalWidthMillimeters: 331,
            physicalHeightMillimeters: 214, scalePercent: 200, name: "Built-in Retina Display")

        _ = try await lender.lend([panel], peerID: Data("peer".utf8), hiDPI: .automatic, arrangement: [])

        #expect(provider.handles[0].activated.map(\.points) == [DisplaySize(width: 1710, height: 1107)])
        #expect(provider.handles[0].activated.map(\.pixels) == [DisplaySize(width: 3420, height: 2214)])
    }

    @Test("Without its preferred resolution a display starts at the native one instead of failing")
    func fallsBackToNative() async throws {
        let provider = FakeVirtualDisplayProvider()
        provider.hidesHiDPIModes = true
        let lender = VirtualDisplayLender(
            provider: provider, online: FakeOnlineDisplays(provider: provider), arrange: { _ in })

        let lent = try await lender.lend(
            [monitor(id: 0, scalePercent: 200)], peerID: Data("peer".utf8), hiDPI: .automatic, arrangement: [])

        let full = DisplaySize(width: 2560, height: 1440)
        #expect(lent.count == 1)
        #expect(provider.handles[0].activated.map(\.points) == [full])
        #expect(provider.handles[0].activated.map(\.pixels) == [full])
    }

    @Test("A lent display that shares Sidecar's unit number is made again in its resolution and place")
    func collidingDisplayIsMadeAgain() async throws {
        let provider = FakeVirtualDisplayProvider()
        let online = FakeOnlineDisplays(provider: provider)
        var moves: [[(id: CGDirectDisplayID, origin: CGPoint)]] = []
        let lender = VirtualDisplayLender(provider: provider, online: online, arrange: { moves.append($0) })
        let lent = try await lender.lend(
            [monitor(id: 0, scalePercent: 200)], peerID: Data("peer".utf8), hiDPI: .automatic, arrangement: [])
        let old = try #require(lent.first?.displayID)
        let resolution = try #require(provider.handles.first?.currentResolution())
        online.units = [old: 4, 900: 4, old + 1: 5]
        online.origins = [old: CGPoint(x: -1280, y: 0)]
        moves = []

        let replacements = try await lender.replaceCollidingDisplays()

        #expect(replacements == [DisplayReplacement(old: old, new: old + 1)])
        #expect(provider.spacerCounts == [0, 1])
        #expect(provider.handles.map(\.displayID) == [old + 1], "the colliding display is gone")
        #expect(provider.createdConfigurations.last == provider.createdConfigurations.first)
        #expect(provider.handles.first?.activated == [resolution])
        #expect(moves.map { $0.map(\.id) } == [[old + 1]])
        #expect(moves.first?.first?.origin == CGPoint(x: -1280, y: 0))
    }

    @Test("Displays with unit numbers of their own are left alone")
    func separateDisplaysStay() async throws {
        let provider = FakeVirtualDisplayProvider()
        let online = FakeOnlineDisplays(provider: provider)
        let lender = VirtualDisplayLender(provider: provider, online: online, arrange: { _ in })
        let lent = try await lender.lend(
            [monitor(id: 0, scalePercent: 100)], peerID: Data("peer".utf8), hiDPI: .automatic, arrangement: [])
        online.units = [lent[0].displayID: 4, 900: 3]

        let replacements = try await lender.replaceCollidingDisplays()

        #expect(replacements.isEmpty)
        #expect(provider.createdConfigurations.count == 1)
    }

    @Test("A display lent while Sidecar holds the number it gets is made again with a spacer")
    func collisionWhileLendingIsResolvedBeforeStreaming() async throws {
        let provider = FakeVirtualDisplayProvider()
        let online = FakeOnlineDisplays(provider: provider)
        online.units = [100: 4, 900: 4]  // the fake's first display is 100
        let lender = VirtualDisplayLender(provider: provider, online: online, arrange: { _ in })

        let lent = try await lender.lend(
            [monitor(id: 0, scalePercent: 100)], peerID: Data("peer".utf8), hiDPI: .automatic, arrangement: [])

        #expect(lent.map(\.displayID) == [101])
        #expect(provider.spacerCounts == [0, 1])
        #expect(provider.handles.map(\.displayID) == [101])
        #expect(provider.handles.first?.activated.count == 1)
    }

    @Test("A display that still collides after every try is kept and not made again on every change")
    func unseparableDisplayIsNotRetried() async throws {
        let provider = FakeVirtualDisplayProvider()
        let online = FakeOnlineDisplays(provider: provider)
        let lender = VirtualDisplayLender(provider: provider, online: online, arrange: { _ in })
        let lent = try await lender.lend(
            [monitor(id: 0, scalePercent: 100)], peerID: Data("peer".utf8), hiDPI: .automatic, arrangement: [])
        let old = lent[0].displayID
        online.units = Dictionary(uniqueKeysWithValues: (old...old + 20).map { ($0, 4) })
        online.units[900] = 4

        let first = try await lender.replaceCollidingDisplays()
        let second = try await lender.replaceCollidingDisplays()

        let tries = Tunables.VirtualDisplay.maximumSpacerCount
        #expect(first.count == 1)
        #expect(provider.spacerCounts == [0] + Array(1...tries))
        #expect(provider.handles.count == 1)
        #expect(second.isEmpty)
    }
}
