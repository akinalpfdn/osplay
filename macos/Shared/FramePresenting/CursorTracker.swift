import CoreBridge

/// Which host cursor shape is drawn for separate-cursor streams, and where. The host sends a new
/// shape just before the position that names it: until that position arrives the old shape stays
/// on screen, since switching at once would hide the cursor while the old position names the old
/// shape. A shape the position already names (it came late, after a loss) is shown at once.
struct CursorTracker {
    /// The shape to draw; nil until the host sends one.
    private(set) var shape: CursorShape?
    private(set) var position: CursorPosition?
    private var waiting: CursorShape?

    /// Returns true when the shape to draw changed.
    @discardableResult
    mutating func receive(_ incoming: CursorShape) -> Bool {
        if shape == nil || position?.shapeID == incoming.shapeID {
            shape = incoming
            waiting = nil
            return true
        }
        waiting = incoming
        return false
    }

    /// Returns true when the shape to draw changed (the position names a shape that was waiting).
    @discardableResult
    mutating func receive(_ incoming: CursorPosition) -> Bool {
        position = incoming
        guard let next = waiting, next.shapeID == incoming.shapeID else { return false }
        shape = next
        waiting = nil
        return true
    }
}
