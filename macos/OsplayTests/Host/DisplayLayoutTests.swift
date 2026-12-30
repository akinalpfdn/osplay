import CoreGraphics
import Testing

@testable import Osplay

@Suite("Display layout")
struct DisplayLayoutTests {
    private let main = CGRect(x: 0, y: 0, width: 1710, height: 1107)

    @Test("A display dropped on top of the main one moves out to the nearest edge")
    func overlapIsResolved() {
        let dropped = CGRect(x: 1500, y: 100, width: 2560, height: 1440)
        let result = DisplayLayout.snap(dropped, among: [main])
        #expect(!result.intersects(main.insetBy(dx: 0.5, dy: 0.5)))
        #expect(result.minX == main.maxX)
    }

    @Test("A display dropped far away comes back to touch its neighbour")
    func gapIsClosed() {
        let dropped = CGRect(x: -3000, y: -2000, width: 1920, height: 1080)
        let result = DisplayLayout.snap(dropped, among: [main])
        let touches = result.maxX == main.minX || result.maxY == main.minY
        #expect(touches)
    }

    @Test("Nearly level tops snap level")
    func edgesAlign() {
        let dropped = CGRect(x: 1800, y: 15, width: 1920, height: 1080)
        let result = DisplayLayout.snap(dropped, among: [main])
        #expect(result.origin == CGPoint(x: 1710, y: 0))
    }

    private let monitors: [(id: UInt8, name: String, size: CGSize)] = [
        (0, "Acer", CGSize(width: 2560, height: 1440)), (1, "VZ239", CGSize(width: 1920, height: 1080)),
    ]
    private let saved = [
        ArrangedMonitor(
            id: 0, name: "Acer", size: CGSize(width: 2560, height: 1440), origin: CGPoint(x: -2560, y: 0)),
        ArrangedMonitor(
            id: 1, name: "VZ239", size: CGSize(width: 1920, height: 1080), origin: CGPoint(x: 0, y: -1080)),
    ]

    @Test("A saved arrangement is reused for the same monitors at the same sizes")
    func savedArrangement() {
        let reused = DisplayLayout.arrangement(for: monitors, saved: saved, main: main.size)
        #expect(reused.map(\.origin) == [CGPoint(x: -2560, y: 0), CGPoint(x: 0, y: -1080)])
    }

    @Test("A monitor at another resolution keeps its place: one above the main display stays above it")
    func resizedMonitorKeepsItsPlace() {
        var resized = monitors
        resized[1].size = CGSize(width: 1280, height: 720)

        let arranged = DisplayLayout.arrangement(for: resized, saved: saved, main: main.size)

        #expect(arranged.map(\.origin) == [CGPoint(x: -2560, y: 0), CGPoint(x: 0, y: -720)])
        #expect(arranged.map(\.size) == resized.map(\.size))
    }

    @Test("Other monitors than the saved ones get the default row")
    func otherMonitorsGetTheDefaultRow() {
        let other: [(id: UInt8, name: String, size: CGSize)] = [(0, "Acer", CGSize(width: 2560, height: 1440))]

        let arranged = DisplayLayout.arrangement(for: other, saved: saved, main: main.size)

        #expect(arranged.map(\.origin) == [CGPoint(x: 1710, y: 0)])
    }

    @Test("A monitor that grows pushes its neighbour along instead of covering it")
    func grownMonitorDoesNotOverlap() {
        let row = [
            ArrangedMonitor(
                id: 0, name: "Acer", size: CGSize(width: 1920, height: 1080), origin: CGPoint(x: 1710, y: 0)),
            ArrangedMonitor(
                id: 1, name: "VZ239", size: CGSize(width: 1920, height: 1080), origin: CGPoint(x: 3630, y: 0)),
        ]

        let arranged = DisplayLayout.arrangement(for: monitors, saved: row, main: main.size)

        #expect(arranged.map(\.origin) == [CGPoint(x: 1710, y: 0), CGPoint(x: 4270, y: 0)])
    }

    private static let acer = CGSize(width: 2560, height: 1440)
    private static let acerScaled = CGSize(width: 1920, height: 1080)
    private static let vz = CGSize(width: 1920, height: 1080)
    private static let vzScaled = CGSize(width: 1440, height: 810)

    /// One case: the saved Acer and VZ239 frames, their new sizes, and the origins they must get.
    struct Case: Sendable, CustomTestStringConvertible {
        let name: String
        let saved: [CGRect]
        let sizes: [CGSize]
        let expected: [CGPoint]
        var testDescription: String { name }
    }

    static let chainCases = [
        Case(
            name: "[Acer][VZ][Mac], both shrink",
            saved: [
                CGRect(origin: CGPoint(x: -4480, y: 0), size: acer), CGRect(origin: CGPoint(x: -1920, y: 0), size: vz),
            ],
            sizes: [acerScaled, vzScaled],
            expected: [CGPoint(x: -3360, y: 0), CGPoint(x: -1440, y: 0)]),
        Case(
            name: "[Acer][VZ][Mac], both grow",
            saved: [
                CGRect(origin: CGPoint(x: -3360, y: 0), size: acerScaled),
                CGRect(origin: CGPoint(x: -1440, y: 0), size: vzScaled),
            ],
            sizes: [acer, vz],
            expected: [CGPoint(x: -4480, y: 0), CGPoint(x: -1920, y: 0)]),
        Case(
            name: "Acer above VZ above the Mac, both shrink",
            saved: [
                CGRect(origin: CGPoint(x: 0, y: -2520), size: acer), CGRect(origin: CGPoint(x: 0, y: -1080), size: vz),
            ],
            sizes: [acerScaled, vzScaled],
            expected: [CGPoint(x: 0, y: -1890), CGPoint(x: 0, y: -810)]),
        Case(
            name: "[Acer][VZ][Mac], only VZ shrinks",
            saved: [
                CGRect(origin: CGPoint(x: -4480, y: 0), size: acer), CGRect(origin: CGPoint(x: -1920, y: 0), size: vz),
            ],
            sizes: [acer, vzScaled],
            expected: [CGPoint(x: -4000, y: 0), CGPoint(x: -1440, y: 0)]),
    ]

    @Test("A chain left of or above the Mac keeps its order and stays connected at new sizes", arguments: chainCases)
    func chainKeepsItsOrder(_ testCase: Case) {
        let savedMonitors = zip([UInt8(0), 1], zip(["Acer", "VZ239"], testCase.saved)).map { id, pair in
            ArrangedMonitor(id: id, name: pair.0, size: pair.1.size, origin: pair.1.origin)
        }
        let current: [(id: UInt8, name: String, size: CGSize)] = [
            (0, "Acer", testCase.sizes[0]), (1, "VZ239", testCase.sizes[1]),
        ]

        let arranged = DisplayLayout.arrangement(for: current, saved: savedMonitors, main: main.size)

        #expect(arranged.map(\.origin) == testCase.expected)
        #expect(arranged.map(\.size) == testCase.sizes)
    }
}
