import CoreBridge
import CoreGraphics
import Foundation

/// A virtual display standing in for one of the viewer's monitors.
struct LentDisplay: Sendable, Hashable {
    let monitor: MonitorDescription
    let displayID: CGDirectDisplayID
    /// Where it sits next to this Mac's main display.
    var arrangement: ArrangedMonitor?
}

/// A lent display made again under a new ID, so it no longer shares another display's unit number.
struct DisplayReplacement: Sendable, Equatable {
    let old: CGDirectDisplayID
    let new: CGDirectDisplayID
}

/// Creates the virtual displays a host session streams; injected so the session can be tested
/// without the window server.
@MainActor
protocol DisplayLending: AnyObject, Sendable {
    /// One display per monitor, ready, in the HiDPI choice's resolution and placed as `arrangement`
    /// says when it still fits these monitors (a row to the right otherwise). All or nothing.
    func lend(
        _ monitors: [MonitorDescription], peerID: Data, hiDPI: HiDPIChoice, arrangement: [ArrangedMonitor]
    ) async throws(VirtualDisplayError) -> [LentDisplay]
    func returnDisplay(_ displayID: CGDirectDisplayID)
    func returnAll()
    /// Makes again every lent display that shares its unit number with another display (one that
    /// connected later, like Sidecar), keeping its resolution and place (issue #71).
    func replaceCollidingDisplays() async throws(VirtualDisplayError) -> [DisplayReplacement]
}

/// One per host session: it returns only the displays it lent, since every session of this Mac
/// shares the provider (DEVPLAN Phase 13b part SYM-03).
@MainActor
final class VirtualDisplayLender: DisplayLending {
    private let provider: any VirtualDisplayProviding
    private let online: any OnlineDisplayReading
    private let isHiDPI: Bool
    private var handles: [any VirtualDisplayHandle] = []
    /// Displays that kept sharing a number after every try; making them again would not help, and
    /// every display made is a new display change to answer.
    private var unseparable: Set<CGDirectDisplayID> = []
    /// Displays this lender removed; the online list may still name them for a moment.
    private var departed: Set<CGDirectDisplayID> = []

    typealias Arrange = @MainActor ([(id: CGDirectDisplayID, origin: CGPoint)]) throws(VirtualDisplayError) -> Void
    private let arrange: Arrange

    init(
        provider: any VirtualDisplayProviding, online: any OnlineDisplayReading = SystemOnlineDisplays(),
        isHiDPI: Bool = Tunables.Host.defaultHiDPI, arrange: @escaping Arrange = DisplayArranger.apply
    ) {
        self.provider = provider
        self.online = online
        self.isHiDPI = isHiDPI
        self.arrange = arrange
    }

    func lend(
        _ monitors: [MonitorDescription], peerID: Data, hiDPI: HiDPIChoice, arrangement: [ArrangedMonitor]
    ) async throws(VirtualDisplayError) -> [LentDisplay] {
        returnAll()
        do throws(VirtualDisplayError) {
            var lent: [(MonitorDescription, any VirtualDisplayHandle)] = []
            for (index, monitor) in monitors.enumerated() {
                let handle = try provider.createDisplay(configuration(monitor, index: index, peerID: peerID))
                handles.append(handle)
                lent.append((monitor, handle))
            }
            var sizes: [(id: UInt8, name: String, size: CGSize)] = []
            for index in lent.indices {
                try await lent[index].1.waitUntilReady()
                lent[index].1 = try await separated(lent[index].1)
            }
            for (monitor, handle) in lent {
                let resolution = try Self.activateInitialResolution(on: handle, for: monitor, choice: hiDPI)
                let points = CGSize(width: resolution.points.width, height: resolution.points.height)
                sizes.append((monitor.id, handle.configuration.name, points))
            }
            let arranged = DisplayLayout.arrangement(
                for: sizes, saved: arrangement, main: DisplayArranger.mainDisplaySize)
            do throws(VirtualDisplayError) {
                try arrange(zip(lent, arranged).map { ($0.1.displayID, $1.origin) })
            } catch {
                // The displays work anywhere; the user can still move them in Osplay's Settings.
                Log.virtualDisplay.error("Arranging displays failed: \(String(describing: error), privacy: .public)")
            }
            return zip(lent, arranged).map { pair, arrangement in
                LentDisplay(monitor: pair.0, displayID: pair.1.displayID, arrangement: arrangement)
            }
        } catch {
            returnAll()
            throw error
        }
    }

    func returnDisplay(_ displayID: CGDirectDisplayID) {
        guard let index = handles.firstIndex(where: { $0.displayID == displayID }) else { return }
        handles.remove(at: index).destroy()
    }

    func returnAll() {
        let lent = handles
        handles = []
        unseparable = []
        for handle in lent {
            handle.destroy()
        }
    }

    func replaceCollidingDisplays() async throws(VirtualDisplayError) -> [DisplayReplacement] {
        let candidates = handles.map(\.displayID).filter { !unseparable.contains($0) }
        let units = knownUnits()
        Log.virtualDisplay.info("Unit numbers after a display change: \(Self.describe(units), privacy: .public)")
        var replacements: [DisplayReplacement] = []
        for displayID in DisplayUnits.colliding(candidates, units: units) {
            guard let old = handles.first(where: { $0.displayID == displayID }) else { continue }
            let resolution = old.currentResolution() ?? old.configuration.nativeResolution
            let origin = online.origin(of: displayID)
            let new: any VirtualDisplayHandle
            do throws(VirtualDisplayError) {
                new = try await separated(old)
            } catch .displayDestroyed {
                break  // returned while it was being made again: the session is ending
            }
            guard new !== old else { continue }  // the collision was gone by the time it was checked again
            Self.activate(resolution, on: new)
            if let origin {
                do throws(VirtualDisplayError) {
                    try arrange([(new.displayID, origin)])
                } catch {
                    Log.virtualDisplay.error(
                        "Moving display \(new.displayID) back failed: \(String(describing: error), privacy: .public)")
                }
            }
            replacements.append(DisplayReplacement(old: displayID, new: new.displayID))
        }
        return replacements
    }

    /// The ready display `handle`, or when it shares its unit number with another display, the
    /// same display made again with one more spacer each time until its number is its own (issue
    /// #71). Throws `.displayDestroyed` when the display is returned meanwhile.
    private func separated(
        _ handle: any VirtualDisplayHandle
    ) async throws(VirtualDisplayError)
        -> any VirtualDisplayHandle
    {
        var current = handle
        for spacerCount in 1...Tunables.VirtualDisplay.maximumSpacerCount {
            guard await collides(current) else { return current }
            guard let index = handles.firstIndex(where: { $0 === current }) else { throw .displayDestroyed }
            Log.virtualDisplay.info(
                "Display \(current.displayID) shares its unit number; making it again with \(spacerCount) spacers")
            // Destroyed first: the new display takes the same identity, so macOS keeps its settings.
            handles.remove(at: index)
            departed.insert(current.displayID)
            current.destroy()
            current = try provider.createDisplay(handle.configuration, spacerCount: spacerCount)
            handles.insert(current, at: index)
            do throws(VirtualDisplayError) {
                try await current.waitUntilReady()
            } catch {
                guard handles.contains(where: { $0 === current }) else { throw .displayDestroyed }
                throw error
            }
            guard handles.contains(where: { $0 === current }) else { throw .displayDestroyed }
        }
        if await collides(current) {
            Log.virtualDisplay.error("Display \(current.displayID) still shares its unit number with another display")
            unseparable.insert(current.displayID)
        }
        return current
    }

    /// Whether the display shares its unit number with another online display. The number reaches
    /// this process a moment after the display is ready; until then nothing is known to collide.
    private func collides(_ handle: any VirtualDisplayHandle) async -> Bool {
        let clock = ContinuousClock()
        let deadline = clock.now + Tunables.VirtualDisplay.readinessTimeout
        var units = knownUnits()
        while units[handle.displayID] == nil, clock.now < deadline, handle.isActive {
            // Cancellation ends the wait like the deadline; the number then stays unknown.
            try? await Task.sleep(for: Tunables.VirtualDisplay.readinessPollInterval)
            units = knownUnits()
        }
        guard let unit = units[handle.displayID] else {
            Log.virtualDisplay.error("Display \(handle.displayID) has no unit number yet")
            return false
        }
        Log.virtualDisplay.info(
            "Display \(handle.displayID) has unit \(unit); \(Self.describe(units), privacy: .public)")
        return !DisplayUnits.colliding([handle.displayID], units: units).isEmpty
    }

    private func knownUnits() -> [CGDirectDisplayID: UInt32] {
        let units = online.unitNumbers()
        departed.formIntersection(units.keys)
        return units.filter { !departed.contains($0.key) }
    }

    private static func describe(_ units: [CGDirectDisplayID: UInt32]) -> String {
        units.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: " ")
    }

    /// The resolution the display had, or the native one when the new display does not offer it.
    private static func activate(_ resolution: DisplayResolution, on handle: any VirtualDisplayHandle) {
        do throws(VirtualDisplayError) {
            try handle.activate(resolution)
        } catch {
            Log.virtualDisplay.error("Display \(handle.displayID) has no \(resolution.points); using the native mode")
            // The native mode is always there; without it the display keeps the default one.
            try? handle.activate(handle.configuration.nativeResolution)
        }
    }

    /// The initial resolution, or the native one when the window server does not offer it: a
    /// missing default must not end the session, and the native mode is always there.
    private static func activateInitialResolution(
        on handle: any VirtualDisplayHandle, for monitor: MonitorDescription, choice: HiDPIChoice
    ) throws(VirtualDisplayError) -> DisplayResolution {
        let preferred = initialResolution(for: monitor, choice: choice, configuration: handle.configuration)
        let native = handle.configuration.nativeResolution
        do throws(VirtualDisplayError) {
            try handle.activate(preferred)
            return preferred
        } catch .resolutionUnavailable where preferred != native {
            Log.virtualDisplay.error(
                "Display \(handle.displayID) has no \(preferred.points) at \(preferred.pixels); using the native mode")
            try handle.activate(native)
            return native
        }
    }

    /// The user's choice for this viewer, or by default the viewer's own scaling: a monitor run
    /// at 100% shows the desktop at full size, a high-density one (150% and up) the crisp HiDPI
    /// resolution.
    static func initialResolution(
        for monitor: MonitorDescription, choice: HiDPIChoice, configuration: VirtualDisplayConfiguration
    ) -> DisplayResolution {
        if choice == .scaled, let scaled = configuration.scaledHiDPIResolution {
            return scaled
        }
        let wantsHiDPI =
            switch choice {
            case .automatic: monitor.scalePercent >= Tunables.Host.hiDPIMinimumScalePercent
            case .always: true
            case .scaled, .never: false
            }
        if wantsHiDPI, let crisp = configuration.crispHiDPIResolution {
            return crisp
        }
        return configuration.nativeResolution
    }

    private func configuration(
        _ monitor: MonitorDescription, index: Int, peerID: Data
    ) throws(VirtualDisplayError) -> VirtualDisplayConfiguration {
        try VirtualDisplayConfiguration(
            name: monitor.name.isEmpty ? String(localized: "host.displayName \(index + 1)") : monitor.name,
            identity: .derived(peerID: peerID, monitorIndex: Int(monitor.id)),
            pixelSize: DisplaySize(width: monitor.widthPixels, height: monitor.heightPixels),
            refreshRate: monitor.refreshRate,
            physicalSizeMillimeters: Self.physicalSize(of: monitor),
            isHiDPI: isHiDPI)
    }

    /// The monitor's size, or for one that reports none (0 mm, which the protocol allows: a TV, a
    /// projector) the size its pixels have at a typical density for its scale. The window server
    /// needs a size; the starting resolution follows the viewer's scale either way.
    static func physicalSize(of monitor: MonitorDescription) -> CGSize {
        if monitor.physicalWidthMillimeters > 0, monitor.physicalHeightMillimeters > 0 {
            return CGSize(width: monitor.physicalWidthMillimeters, height: monitor.physicalHeightMillimeters)
        }
        let dotsPerMillimeter =
            Tunables.Host.unknownSizeDotsPerInch * Double(max(monitor.scalePercent, 100)) / 100 / 25.4
        return CGSize(
            width: (Double(monitor.widthPixels) / dotsPerMillimeter).rounded(),
            height: (Double(monitor.heightPixels) / dotsPerMillimeter).rounded())
    }
}
