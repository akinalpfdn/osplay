import CoreBridge
import CoreGraphics
import Foundation
import Testing

@testable import Osplay

/// Runs against the real window server: displays really appear while these tests run.
/// Kept out of the default scheme; run with the OsplayHardware scheme (docs/BUILDING.md).
@MainActor
@Suite("CGVirtualDisplay on this Mac", .serialized)
struct CGVirtualDisplayProviderHardwareTests {
    private static let peerID = Data("osplay-hardware-test-peer".utf8)

    private func configuration(
        index: Int, isHiDPI: Bool = true, pixelSize: DisplaySize = DisplaySize(width: 2560, height: 1440),
        refreshRate: Double = 60
    ) throws -> VirtualDisplayConfiguration {
        try VirtualDisplayConfiguration(
            name: "Osplay Hardware Test \(index + 1)",
            identity: .derived(peerID: Self.peerID, monitorIndex: index),
            pixelSize: pixelSize,
            refreshRate: refreshRate,
            physicalSizeMillimeters: CGSize(width: 597, height: 336),
            isHiDPI: isHiDPI
        )
    }

    private static func onlineDisplays() -> Set<CGDirectDisplayID> {
        var ids = [CGDirectDisplayID](repeating: 0, count: 32)
        var count: UInt32 = 0
        guard CGGetOnlineDisplayList(UInt32(ids.count), &ids, &count) == .success else { return [] }
        return Set(ids.prefix(Int(count)))
    }

    /// The window server applies changes asynchronously.
    private static func waitUntil(_ condition: () -> Bool) async throws -> Bool {
        for _ in 0..<40 where !condition() {
            try await Task.sleep(for: .milliseconds(50))
        }
        return condition()
    }

    @Test("Two displays exist at the same time and disappear when destroyed")
    func twoSimultaneousDisplays() async throws {
        let provider = CGVirtualDisplayProvider()
        let first = try provider.createDisplay(configuration(index: 0))
        let second = try provider.createDisplay(configuration(index: 1))
        let ids: Set = [first.displayID, second.displayID]

        #expect(try await Self.waitUntil { ids.isSubset(of: Self.onlineDisplays()) })

        provider.destroyAll()

        #expect(provider.displays.isEmpty)
        #expect(try await Self.waitUntil { ids.isDisjoint(with: Self.onlineDisplays()) })
    }

    @Test("The crisp HiDPI resolution is offered and can be activated")
    func activatesCrispHiDPI() async throws {
        let provider = CGVirtualDisplayProvider()
        defer { provider.destroyAll() }
        let handle = try provider.createDisplay(configuration(index: 0))
        let crisp = try #require(handle.configuration.crispHiDPIResolution)

        try await handle.waitUntilReady()
        #expect(handle.availableResolutions().contains(crisp))
        try handle.activate(crisp)

        #expect(try await Self.waitUntil { handle.currentResolution()?.pixels == crisp.pixels })
        #expect(handle.currentResolution()?.points == crisp.points)
    }

    @Test(
        "The crisp resolution activates at a Windows monitor's fractional refresh rate",
        arguments: [59.951, 143.981, 59.94])
    func activatesCrispAtFractionalRefresh(refreshRate: Double) async throws {
        let provider = CGVirtualDisplayProvider()
        defer { provider.destroyAll() }
        let handle = try provider.createDisplay(
            configuration(index: 0, pixelSize: DisplaySize(width: 1920, height: 1080), refreshRate: refreshRate))
        let crisp = try #require(handle.configuration.crispHiDPIResolution)

        try await handle.waitUntilReady()
        try handle.activate(crisp)

        #expect(try await Self.waitUntil { handle.currentResolution()?.pixels == crisp.pixels })
    }

    @Test(
        "Sharp text, more space is offered and activates on 1080p and 1440p monitors",
        arguments: [DisplaySize(width: 1920, height: 1080), DisplaySize(width: 2560, height: 1440)])
    func activatesScaledHiDPI(monitor: DisplaySize) async throws {
        let provider = CGVirtualDisplayProvider()
        defer { provider.destroyAll() }
        let handle = try provider.createDisplay(configuration(index: 0, pixelSize: monitor, refreshRate: 59.951))
        let scaled = try #require(handle.configuration.scaledHiDPIResolution)

        try await handle.waitUntilReady()
        try handle.activate(scaled)

        #expect(try await Self.waitUntil { handle.currentResolution()?.pixels == scaled.pixels })
        #expect(handle.currentResolution()?.points == scaled.points)
    }

    @Test("The native one-point-per-pixel resolution activates on a HiDPI display")
    func activatesNativeResolution() async throws {
        let provider = CGVirtualDisplayProvider()
        defer { provider.destroyAll() }
        let handle = try provider.createDisplay(configuration(index: 0, refreshRate: 59.951))
        let native = handle.configuration.nativeResolution

        try await handle.waitUntilReady()
        try handle.activate(native)

        #expect(try await Self.waitUntil { handle.currentResolution()?.points == native.points })
        #expect(handle.currentResolution()?.pixels == native.pixels)
    }

    @Test("A virtual display can be moved in the arrangement like a physical one")
    func canBeArranged() async throws {
        let provider = CGVirtualDisplayProvider()
        defer { provider.destroyAll() }
        let handle = try provider.createDisplay(configuration(index: 0))
        try await handle.waitUntilReady()
        try handle.activate(handle.configuration.nativeResolution)
        #expect(try await Self.waitUntil { CGDisplayBounds(handle.displayID).width == 2560 })
        let main = CGDisplayBounds(CGMainDisplayID())
        let before = CGDisplayBounds(handle.displayID)

        // Above the main display, centred: a position macOS would not choose by itself.
        let target = CGPoint(x: Int(main.midX) - 1280, y: Int(main.minY) - 1440)
        var config: CGDisplayConfigRef?
        #expect(CGBeginDisplayConfiguration(&config) == .success)
        #expect(CGConfigureDisplayOrigin(config, handle.displayID, Int32(target.x), Int32(target.y)) == .success)
        #expect(CGCompleteDisplayConfiguration(config, .forSession) == .success)

        #expect(try await Self.waitUntil { CGDisplayBounds(handle.displayID).origin == target })
        print("arrangement: before \(before), after \(CGDisplayBounds(handle.displayID))")
    }

    @Test("A display created after modes were queried still reports its resolutions")
    func modesVisibleForLaterDisplays() async throws {
        let provider = CGVirtualDisplayProvider()
        defer { provider.destroyAll() }
        let first = try provider.createDisplay(configuration(index: 0))
        try await first.waitUntilReady()
        #expect(!first.availableResolutions().isEmpty)

        let second = try provider.createDisplay(configuration(index: 1))
        try await second.waitUntilReady()

        let crisp = try #require(second.configuration.crispHiDPIResolution)
        #expect(second.availableResolutions().contains(crisp))
        try second.activate(crisp)
    }

    @Test("A recreated display with the same identity returns to the same position")
    func identityRestoresArrangement() async throws {
        let provider = CGVirtualDisplayProvider()
        let handle = try provider.createDisplay(configuration(index: 0))
        #expect(try await Self.waitUntil { Self.onlineDisplays().contains(handle.displayID) })
        let origin = CGDisplayBounds(handle.displayID).origin
        let oldID = handle.displayID
        provider.destroyAll()
        #expect(try await Self.waitUntil { !Self.onlineDisplays().contains(oldID) })

        let recreated = try provider.createDisplay(configuration(index: 0))
        defer { provider.destroyAll() }
        #expect(try await Self.waitUntil { Self.onlineDisplays().contains(recreated.displayID) })

        #expect(CGDisplayBounds(recreated.displayID).origin == origin)
    }

    @Test(
        "The display's colours are sRGB, so capture's BT.709 conversion leaves them as they are",
        arguments: [[1.0, 0, 0], [0, 1.0, 0], [0, 0, 1.0], [1.0, 1.0, 1.0], [0.5, 0.5, 0.5]])
    func colorSpaceIsSRGB(components: [Double]) async throws {
        let provider = CGVirtualDisplayProvider()
        defer { provider.destroyAll() }
        let handle = try provider.createDisplay(configuration(index: 0))
        try await handle.waitUntilReady()
        let displaySpace = CGDisplayCopyColorSpace(handle.displayID)
        let sRGB = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        let color = try #require(
            CGColor(colorSpace: displaySpace, components: components.map { CGFloat($0) } + [1]))

        let converted = try #require(color.converted(to: sRGB, intent: .relativeColorimetric, options: nil))
        let channels = try #require(converted.components).prefix(3)

        let spaceName = displaySpace.name.map { $0 as String } ?? "unnamed"
        print("colour \(components) on \(spaceName) -> sRGB \(Array(channels))")
        for (expected, actual) in zip(components, channels) {
            #expect(abs(expected - Double(actual)) < 0.02)
        }
    }

    @Test("Duplicate identities and a display past the total limit are refused")
    func enforcesLimits() throws {
        let provider = CGVirtualDisplayProvider()
        defer { provider.destroyAll() }
        let limit = Tunables.VirtualDisplay.maximumTotalCount
        _ = try provider.createDisplay(configuration(index: 0))

        #expect(throws: VirtualDisplayError.duplicateIdentity) {
            try provider.createDisplay(configuration(index: 0))
        }
        for index in 1..<limit {
            _ = try provider.createDisplay(configuration(index: index))
        }
        #expect(throws: VirtualDisplayError.tooManyDisplays) {
            try provider.createDisplay(configuration(index: limit))
        }
    }

    @Test("Updating the configuration keeps the display ID")
    func updateKeepsDisplayID() async throws {
        let provider = CGVirtualDisplayProvider()
        defer { provider.destroyAll() }
        let handle = try provider.createDisplay(configuration(index: 0))
        let id = handle.displayID

        try handle.updateConfiguration(configuration(index: 0, isHiDPI: false))

        #expect(handle.displayID == id)
        #expect(try await Self.waitUntil { Self.onlineDisplays().contains(id) })
    }

    /// A display made like Sidecar makes its own: the provider takes any unit number; only the
    /// lender checks it.
    private func otherAppConfiguration(index: Int) throws -> VirtualDisplayConfiguration {
        try VirtualDisplayConfiguration(
            name: "Osplay Hardware Test Other \(index + 1)",
            identity: .derived(peerID: Data("osplay-hardware-test-other-app".utf8), monitorIndex: index),
            pixelSize: DisplaySize(width: 1920, height: 1080), refreshRate: 60,
            physicalSizeMillimeters: CGSize(width: 527, height: 296), isHiDPI: false)
    }

    private static let monitor = MonitorDescription(
        id: 0, widthPixels: 2560, heightPixels: 1440, refreshMillihertz: 60_000, physicalWidthMillimeters: 597,
        physicalHeightMillimeters: 336, scalePercent: 100, name: "Osplay Hardware Test")

    private static func sharesUnit(_ displayID: CGDirectDisplayID) -> Bool {
        let unit = CGDisplayUnitNumber(displayID)
        return Self.onlineDisplays().contains { $0 != displayID && CGDisplayUnitNumber($0) == unit }
    }

    @Test("A display that would get another display's unit number gets one of its own (issue #71)")
    func newDisplayAvoidsATakenUnit() async throws {
        let otherApp = CGVirtualDisplayProvider()
        let lender = VirtualDisplayLender(provider: CGVirtualDisplayProvider())
        defer {
            lender.returnAll()
            otherApp.destroyAll()
        }
        let first = try otherApp.createDisplay(otherAppConfiguration(index: 0))
        let second = try otherApp.createDisplay(otherAppConfiguration(index: 1))
        let firstID = first.displayID
        #expect(try await Self.waitUntil { Self.onlineDisplays().isSuperset(of: [firstID, second.displayID]) })
        first.destroy()
        #expect(try await Self.waitUntil { !Self.onlineDisplays().contains(firstID) })

        // Without spacers macOS gives it the number of the other app's second display.
        let lent = try await lender.lend([Self.monitor], peerID: Self.peerID, hiDPI: .automatic, arrangement: [])
        let displayID = try #require(lent.first?.displayID)

        print("units: other \(CGDisplayUnitNumber(second.displayID)), Osplay \(CGDisplayUnitNumber(displayID))")
        #expect(!Self.sharesUnit(displayID))
    }

    @Test("A lent display whose unit number a later display takes is made again with one of its own (issue #71)")
    func lentDisplayMovesAwayFromALaterDisplay() async throws {
        let otherApp = CGVirtualDisplayProvider()
        let provider = CGVirtualDisplayProvider()
        let lender = VirtualDisplayLender(provider: provider)
        defer {
            lender.returnAll()
            otherApp.destroyAll()
        }
        let sidecar = try otherApp.createDisplay(otherAppConfiguration(index: 0))
        let sidecarID = sidecar.displayID
        let lent = try await lender.lend([Self.monitor], peerID: Self.peerID, hiDPI: .automatic, arrangement: [])
        let old = try #require(lent.first?.displayID)

        // Sidecar reconnects: its new display gets the number of the one lent meanwhile.
        sidecar.destroy()
        #expect(try await Self.waitUntil { !Self.onlineDisplays().contains(sidecarID) })
        let reconnected = try otherApp.createDisplay(otherAppConfiguration(index: 0))
        #expect(try await Self.waitUntil { Self.onlineDisplays().contains(reconnected.displayID) })
        print("units: Sidecar \(CGDisplayUnitNumber(reconnected.displayID)), lent \(CGDisplayUnitNumber(old))")
        try #require(Self.sharesUnit(old), "the collision this test is about did not happen")

        let replacements = try await lender.replaceCollidingDisplays()

        let new = try #require(replacements.first?.new)
        #expect(replacements.map(\.old) == [old])
        #expect(
            try await Self.waitUntil { Self.onlineDisplays().contains(new) && !Self.onlineDisplays().contains(old) })
        print("units after: Sidecar \(CGDisplayUnitNumber(reconnected.displayID)), lent \(CGDisplayUnitNumber(new))")
        #expect(!Self.sharesUnit(new))
        #expect(!Self.sharesUnit(reconnected.displayID))
    }
}
