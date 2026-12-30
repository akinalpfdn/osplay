import CoreGraphics
import Testing

@testable import Osplay

@Suite("Display unit numbers")
struct DisplayUnitsTests {
    @Test("A display that shares its unit number with another display collides")
    func sharedUnitCollides() {
        let colliding = DisplayUnits.colliding([10], units: [1: 1, 10: 4, 20: 4])

        #expect(colliding == [10])
    }

    @Test("A display with a unit number of its own does not collide")
    func ownUnitDoesNotCollide() {
        let colliding = DisplayUnits.colliding([10], units: [1: 1, 10: 4, 20: 5])

        #expect(colliding.isEmpty)
    }

    @Test("Of two candidates sharing a unit number only the later is moved")
    func laterCandidateMoves() {
        let colliding = DisplayUnits.colliding([10, 11], units: [10: 4, 11: 4])

        #expect(colliding == [11])
    }

    @Test("Two candidates that both share a unit number with Sidecar both collide")
    func everyCandidateSharingWithAnotherDisplayCollides() {
        let colliding = DisplayUnits.colliding([10, 11], units: [10: 4, 11: 4, 20: 4])

        #expect(colliding == [10, 11])
    }

    @Test("A display that is no longer online does not collide")
    func offlineCandidateIsSkipped() {
        let colliding = DisplayUnits.colliding([10], units: [20: 4])

        #expect(colliding.isEmpty)
    }
}
