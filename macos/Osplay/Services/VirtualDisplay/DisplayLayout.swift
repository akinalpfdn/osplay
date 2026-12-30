import CoreGraphics
import Foundation

/// One of a viewer's monitors in this Mac's display arrangement. `origin` is relative to the top-left
/// corner of this Mac's main display, in points (y grows downwards, as in Quartz).
struct ArrangedMonitor: Codable, Hashable, Sendable, Identifiable {
    let id: UInt8
    var name: String
    var size: CGSize
    var origin: CGPoint

    var frame: CGRect { CGRect(origin: origin, size: size) }
}

/// Keeps an arrangement valid the way System Settings does: displays never overlap, and a dropped
/// display ends up touching the main display or another display along an edge.
enum DisplayLayout {
    /// Within this distance a dropped display's edge lines up with a neighbour's (points).
    static let alignmentSnap: CGFloat = 24

    /// Where `moving` lands when dropped among `fixed` (the main display and the other monitors).
    static func snap(_ moving: CGRect, among fixed: [CGRect]) -> CGRect {
        guard !fixed.isEmpty else { return moving }
        let candidates = fixed.flatMap { attachments(of: moving, to: $0) }
            .filter { candidate in !fixed.contains { $0.intersects(candidate.insetBy(dx: 0.5, dy: 0.5)) } }
        guard
            let best = candidates.min(by: { distance($0.origin, moving.origin) < distance($1.origin, moving.origin) })
        else { return moving }
        return aligned(best, among: fixed)
    }

    /// The default row: every monitor to the right of the main display, tops aligned, in the
    /// viewer's order (left to right on the viewer).
    static func defaultArrangement(
        for monitors: [(id: UInt8, name: String, size: CGSize)], main: CGSize
    ) -> [ArrangedMonitor] {
        var x = main.width
        return monitors.map { monitor in
            defer { x += monitor.size.width }
            return ArrangedMonitor(id: monitor.id, name: monitor.name, size: monitor.size, origin: CGPoint(x: x, y: 0))
        }
    }

    /// `saved` when it describes exactly these monitors, otherwise the default row. When sizes
    /// changed (another resolution choice) every monitor keeps its place relative to its saved
    /// neighbours: starting at the main display, each one is attached again to the neighbour it
    /// touched, on the same side and with the touching edge kept, so a chain to the left of or above
    /// the main display stays in order and connected.
    static func arrangement(
        for monitors: [(id: UInt8, name: String, size: CGSize)], saved: [ArrangedMonitor], main: CGSize
    ) -> [ArrangedMonitor] {
        let pairs = monitors.compactMap { monitor in saved.first { $0.id == monitor.id }.map { (monitor, $0) } }
        guard saved.count == monitors.count, pairs.count == monitors.count else {
            return defaultArrangement(for: monitors, main: main)
        }
        let frames =
            pairs.allSatisfy { $0.0.size == $0.1.size }
            ? Dictionary(uniqueKeysWithValues: pairs.map { ($0.0.id, $0.1.frame) })
            : reattached(pairs.map { (id: $0.0.id, saved: $0.1.frame, size: $0.0.size) }, main: main)
        return pairs.compactMap { monitor, _ in
            frames[monitor.id].map {
                ArrangedMonitor(id: monitor.id, name: monitor.name, size: monitor.size, origin: $0.origin)
            }
        }
    }

    /// New frames for monitors at new sizes, placed outwards from the main display through the
    /// saved layout's neighbours. A monitor that touched nothing placed is snapped from its saved origin.
    private static func reattached(
        _ monitors: [(id: UInt8, saved: CGRect, size: CGSize)], main: CGSize
    ) -> [UInt8: CGRect] {
        let mainFrame = CGRect(origin: .zero, size: main)
        // Saved and new frames of everything placed so far; the main display does not change.
        var placed: [(saved: CGRect, new: CGRect)] = [(mainFrame, mainFrame)]
        var result: [UInt8: CGRect] = [:]
        var pending = monitors
        while !pending.isEmpty {
            let found = pending.indices.lazy.compactMap { index in
                placed.lazy.compactMap { anchor in
                    attached(pending[index].saved, size: pending[index].size, to: anchor)
                }.first.map { (index: index, frame: $0) }
            }.first
            let monitor = pending.remove(at: found?.index ?? pending.startIndex)
            let start = found?.frame ?? CGRect(origin: monitor.saved.origin, size: monitor.size)
            let others = placed.map(\.new)
            let overlaps = others.contains { $0.intersects(start.insetBy(dx: 0.5, dy: 0.5)) }
            let frame = found == nil || overlaps ? snap(start, among: others) : start
            result[monitor.id] = frame
            placed.append((monitor.saved, frame))
        }
        return result
    }

    /// Where a monitor saved at `saved` lands at `size` when it touched `anchor` along an edge: on the
    /// same side of the anchor's new frame, the shared edge kept, the offset along it kept as far as
    /// the edges still overlap. Nil when the saved frames did not touch.
    private static func attached(
        _ saved: CGRect, size: CGSize, to anchor: (saved: CGRect, new: CGRect)
    ) -> CGRect? {
        let overlapsVertically = saved.minY < anchor.saved.maxY && saved.maxY > anchor.saved.minY
        let overlapsHorizontally = saved.minX < anchor.saved.maxX && saved.maxX > anchor.saved.minX
        let y = min(
            max(anchor.new.minY + saved.minY - anchor.saved.minY, anchor.new.minY - size.height + 1),
            anchor.new.maxY - 1)
        let x = min(
            max(anchor.new.minX + saved.minX - anchor.saved.minX, anchor.new.minX - size.width + 1),
            anchor.new.maxX - 1)
        let origin: CGPoint
        if overlapsVertically, isLevel(saved.maxX, anchor.saved.minX) {
            origin = CGPoint(x: anchor.new.minX - size.width, y: y)
        } else if overlapsVertically, isLevel(saved.minX, anchor.saved.maxX) {
            origin = CGPoint(x: anchor.new.maxX, y: y)
        } else if overlapsHorizontally, isLevel(saved.maxY, anchor.saved.minY) {
            origin = CGPoint(x: x, y: anchor.new.minY - size.height)
        } else if overlapsHorizontally, isLevel(saved.minY, anchor.saved.maxY) {
            origin = CGPoint(x: x, y: anchor.new.maxY)
        } else {
            return nil
        }
        return CGRect(origin: origin, size: size)
    }

    private static func isLevel(_ a: CGFloat, _ b: CGFloat) -> Bool {
        abs(a - b) < 0.5
    }

    /// The four positions where `moving` touches `target`, sliding along the shared edge as little
    /// as needed to keep the edges overlapping.
    private static func attachments(of moving: CGRect, to target: CGRect) -> [CGRect] {
        let x = min(max(moving.minX, target.minX - moving.width + 1), target.maxX - 1)
        let y = min(max(moving.minY, target.minY - moving.height + 1), target.maxY - 1)
        return [
            CGRect(origin: CGPoint(x: target.maxX, y: y), size: moving.size),
            CGRect(origin: CGPoint(x: target.minX - moving.width, y: y), size: moving.size),
            CGRect(origin: CGPoint(x: x, y: target.minY - moving.height), size: moving.size),
            CGRect(origin: CGPoint(x: x, y: target.maxY), size: moving.size),
        ]
    }

    /// Lines the rectangle's edges up with a neighbour's when they are nearly level.
    private static func aligned(_ rect: CGRect, among fixed: [CGRect]) -> CGRect {
        var result = rect
        for other in fixed {
            let touchingSide = rect.minX == other.maxX || rect.maxX == other.minX
            let touchingTopOrBottom = rect.minY == other.maxY || rect.maxY == other.minY
            if touchingSide {
                for (edge, target) in [(rect.minY, other.minY), (rect.maxY, other.maxY)]
                where abs(edge - target) < alignmentSnap {
                    let moved = result.offsetBy(dx: 0, dy: target - edge)
                    if !fixed.contains(where: { $0.intersects(moved.insetBy(dx: 0.5, dy: 0.5)) }) { result = moved }
                    break
                }
            }
            if touchingTopOrBottom {
                for (edge, target) in [(rect.minX, other.minX), (rect.maxX, other.maxX)]
                where abs(edge - target) < alignmentSnap {
                    let moved = result.offsetBy(dx: target - edge, dy: 0)
                    if !fixed.contains(where: { $0.intersects(moved.insetBy(dx: 0.5, dy: 0.5)) }) { result = moved }
                    break
                }
            }
        }
        return result
    }

    private static func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
        hypot(a.x - b.x, a.y - b.y)
    }
}
