import CoreBridge
import Foundation
import Testing

@testable import Osplay

@Suite("Cursor tracker")
struct CursorTrackerTests {
    private func shape(_ id: UInt32) -> CursorShape {
        CursorShape(streamID: 0, shapeID: id, width: 1, height: 1, hotspotX: 0, hotspotY: 0, bgra: Data(count: 4))
    }

    private func position(naming id: UInt32) -> CursorPosition {
        CursorPosition(streamID: 0, isVisible: true, shapeID: id, x: 10, y: 20, captureTimeMicroseconds: 0)
    }

    @Test("The first shape is drawn at once")
    func firstShape() {
        var tracker = CursorTracker()
        let firstShown = tracker.receive(shape(1))
        #expect(firstShown)
        #expect(tracker.shape?.shapeID == 1)
    }

    @Test("The old shape stays until a position names the new one")
    func handOver() {
        var tracker = CursorTracker()
        tracker.receive(shape(1))
        tracker.receive(position(naming: 1))

        let switchedAtOnce = tracker.receive(shape(2))
        #expect(!switchedAtOnce)
        #expect(tracker.shape?.shapeID == 1)
        let handedOver = tracker.receive(position(naming: 2))
        #expect(handedOver)
        #expect(tracker.shape?.shapeID == 2)
    }

    @Test("A shape that arrives after the position naming it is drawn at once")
    func lateShape() {
        var tracker = CursorTracker()
        tracker.receive(shape(1))
        tracker.receive(position(naming: 2))

        let lateShown = tracker.receive(shape(2))
        #expect(lateShown)
        #expect(tracker.shape?.shapeID == 2)
    }

    @Test("A position for the drawn shape changes nothing")
    func samePosition() {
        var tracker = CursorTracker()
        tracker.receive(shape(1))
        let redrawn = tracker.receive(position(naming: 1))
        #expect(!redrawn)
        #expect(tracker.position?.x == 10)
    }
}
