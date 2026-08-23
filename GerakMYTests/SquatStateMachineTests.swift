import XCTest
@testable import GerakMY

final class SquatStateMachineTests: XCTestCase {
    func testCountsAFullSquat() {
        var machine = SquatStateMachine()
        let angles: [Double] = [168, 168, 168, 140, 118, 100, 98, 98, 120, 145, 162, 164, 166]
        let events = angles.map { angle in
            machine.consume(measurement(angle: angle))
        }
        XCTAssertEqual(events.filter { if case .validRep = $0 { true } else { false } }.count, 1)
    }

    func testRejectsShallowSquat() {
        var machine = SquatStateMachine()
        let angles: [Double] = [168, 168, 168, 145, 132, 124, 132, 150, 164, 166, 168]
        let events = angles.map { angle in
            machine.consume(measurement(angle: angle, confidence: 0.94))
        }
        XCTAssertFalse(events.contains { if case .validRep = $0 { true } else { false } })
    }

    func testRejectsFramesWithoutFullBody() {
        var machine = SquatStateMachine()
        let event = machine.consume(measurement(angle: 95, fullBodyVisible: false))
        XCTAssertEqual(event, .cue("Step back until your hips, knees and ankles are visible"))
    }

    func testCountsWithModerateLiveVisionConfidence() {
        var machine = SquatStateMachine()
        let angles: [Double] = [168, 168, 140, 112, 98, 96, 122, 150, 162, 166]
        let events = angles.map { angle in
            machine.consume(measurement(angle: angle, confidence: 0.45))
        }
        XCTAssertEqual(events.filter { if case .validRep = $0 { true } else { false } }.count, 1)
    }

    func testRejectsUnreliableVisionConfidence() {
        var machine = SquatStateMachine()
        let event = machine.consume(measurement(angle: 95, confidence: 0.20))
        XCTAssertEqual(event, .cue("Hold still — improving pose confidence"))
    }

    func testRejectsAsymmetricSquat() {
        var machine = SquatStateMachine()
        let event = machine.consume(measurement(angle: 95, bilateralSymmetryScore: 0.4))
        XCTAssertEqual(event, .cue("Balance your weight evenly between both legs"))
    }

    func testBadFormDuringAttemptCannotBeRescuedByGoodFrames() {
        var machine = SquatStateMachine()
        let angles: [Double] = [168, 168, 145, 120, 96, 96, 122, 150, 164, 168]
        let events = angles.enumerated().map { index, angle in
            machine.consume(measurement(
                angle: angle,
                bilateralSymmetryScore: index == 3 ? 0.35 : 0.92
            ))
        }

        XCTAssertFalse(events.contains { if case .validRep = $0 { true } else { false } })
        XCTAssertTrue(events.contains(.cue("Balance your weight evenly between both legs")))
    }

    func testGoodAttemptAfterRejectedAttemptStillCounts() {
        var machine = SquatStateMachine()
        let rejectedAngles: [Double] = [168, 168, 145, 120, 96, 96, 122, 150, 164, 168]
        _ = rejectedAngles.enumerated().map { index, angle in
            machine.consume(measurement(
                angle: angle,
                bilateralSymmetryScore: index == 3 ? 0.35 : 0.92
            ))
        }
        let validAngles: [Double] = [168, 145, 118, 98, 96, 122, 150, 164, 168]
        let events = validAngles.map { machine.consume(measurement(angle: $0)) }

        XCTAssertEqual(events.filter { if case .validRep = $0 { true } else { false } }.count, 1)
    }

    private func measurement(
        angle: Double,
        confidence: Double = 0.92,
        fullBodyVisible: Bool = true,
        bilateralSymmetryScore: Double = 0.9
    ) -> SquatMeasurement {
        .init(
            kneeAngle: angle,
            confidence: confidence,
            fullBodyVisible: fullBodyVisible,
            kneeTrackingScore: 0.9,
            torsoAlignmentScore: 0.9,
            bilateralSymmetryScore: bilateralSymmetryScore
        )
    }
}
