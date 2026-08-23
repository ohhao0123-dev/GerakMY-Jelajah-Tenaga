import XCTest
@testable import GerakMY

final class SquatStateMachineTests: XCTestCase {
    func testCountsAFullSquat() {
        var machine = SquatStateMachine()
        let angles: [Double] = [168, 168, 168, 140, 118, 100, 98, 98, 120, 145, 162, 164, 166]
        let events = angles.map { angle in
            machine.consume(.init(kneeAngle: angle, confidence: 0.92, fullBodyVisible: true, kneeTrackingScore: 0.9))
        }
        XCTAssertEqual(events.filter { if case .validRep = $0 { true } else { false } }.count, 1)
    }

    func testRejectsShallowSquat() {
        var machine = SquatStateMachine()
        let angles: [Double] = [168, 168, 168, 145, 132, 124, 132, 150, 164, 166, 168]
        let events = angles.map { angle in
            machine.consume(.init(kneeAngle: angle, confidence: 0.94, fullBodyVisible: true, kneeTrackingScore: 0.9))
        }
        XCTAssertFalse(events.contains { if case .validRep = $0 { true } else { false } })
    }

    func testRejectsFramesWithoutFullBody() {
        var machine = SquatStateMachine()
        let event = machine.consume(.init(kneeAngle: 95, confidence: 0.9, fullBodyVisible: false, kneeTrackingScore: 0.9))
        XCTAssertEqual(event, .cue("Step back until your hips, knees and ankles are visible"))
    }
}
