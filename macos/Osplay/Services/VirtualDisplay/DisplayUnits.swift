import CoreGraphics
import Foundation

/// Unit numbers (`CGDisplayUnitNumber`) of the displays that are online.
///
/// macOS numbers a new virtual display by how many virtual displays are online, not by which
/// numbers are free, so a display that reconnects (Sidecar, another app's, or one of Osplay's) can
/// get the number another display still has. ScreenCaptureKit then captures the other display:
/// a viewer shows the iPad's desktop, or Sidecar shows the viewer's display (issue #71).
enum DisplayUnits {
    /// The candidates that share their unit number with another online display. Of two candidates
    /// sharing one, only the later is listed: moving one of them is enough.
    static func colliding(
        _ candidates: [CGDirectDisplayID], units: [CGDirectDisplayID: UInt32]
    ) -> [CGDirectDisplayID] {
        candidates.enumerated().compactMap { index, candidate in
            guard let unit = units[candidate] else { return nil }
            let later = Set(candidates.suffix(from: index + 1))
            let shared = units.contains { other, otherUnit in
                other != candidate && otherUnit == unit && !later.contains(other)
            }
            return shared ? candidate : nil
        }
    }
}

/// What the lender reads about the displays that are online; injected so it can be tested.
@MainActor
protocol OnlineDisplayReading: AnyObject {
    /// Unit number per online display, leaving out those not known yet.
    func unitNumbers() -> [CGDirectDisplayID: UInt32]
    /// Where the display sits in the desktop, or `nil` when it is not online.
    func origin(of displayID: CGDirectDisplayID) -> CGPoint?
}

@MainActor
final class SystemOnlineDisplays: OnlineDisplayReading {
    /// Only the numbers known to this process: a new display's arrives a moment after it is made
    /// (until then the number reads as `UInt32.max`, measured 2026-12-30).
    func unitNumbers() -> [CGDirectDisplayID: UInt32] {
        let units = Self.onlineDisplays().map { ($0, CGDisplayUnitNumber($0)) }.filter { $0.1 != UInt32.max }
        return Dictionary(uniqueKeysWithValues: units)
    }

    func origin(of displayID: CGDirectDisplayID) -> CGPoint? {
        guard Self.onlineDisplays().contains(displayID) else { return nil }
        return CGDisplayBounds(displayID).origin
    }

    static func onlineDisplays() -> [CGDirectDisplayID] {
        var count: UInt32 = 0
        guard CGGetOnlineDisplayList(0, nil, &count) == .success, count > 0 else { return [] }
        var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
        guard CGGetOnlineDisplayList(count, &ids, &count) == .success else { return [] }
        return Array(ids.prefix(Int(count)))
    }
}

/// Tells when a display was added to the system, e.g. Sidecar connecting.
enum DisplayAdditions {
    /// One element per display added; bursts collapse into one. Ends when the consumer stops.
    @MainActor
    static func stream() -> AsyncStream<Void> {
        let (stream, continuation) = AsyncStream.makeStream(of: Void.self, bufferingPolicy: .bufferingNewest(1))
        let box = Unmanaged.passRetained(Box(continuation)).toOpaque()
        CGDisplayRegisterReconfigurationCallback(callback, box)
        let address = UInt(bitPattern: box)
        continuation.onTermination = { _ in
            // Removed on the main thread, where the callbacks arrive, so none runs on a released box.
            Task { @MainActor in
                guard let box = UnsafeMutableRawPointer(bitPattern: address) else { return }
                CGDisplayRemoveReconfigurationCallback(callback, box)
                Unmanaged<Box>.fromOpaque(box).release()
            }
        }
        return stream
    }

    private final class Box: Sendable {
        let continuation: AsyncStream<Void>.Continuation
        init(_ continuation: AsyncStream<Void>.Continuation) { self.continuation = continuation }
    }

    private static let callback: CGDisplayReconfigurationCallBack = { _, flags, userInfo in
        // Each change is reported twice: before (begin flag) and after it is applied.
        guard let userInfo, flags.contains(.addFlag), !flags.contains(.beginConfigurationFlag) else { return }
        Unmanaged<Box>.fromOpaque(userInfo).takeUnretainedValue().continuation.yield()
    }
}
