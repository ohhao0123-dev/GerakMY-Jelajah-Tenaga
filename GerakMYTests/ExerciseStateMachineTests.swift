import CoreGraphics
import XCTest
@testable import GerakMY

final class ExerciseStateMachineTests: XCTestCase {
    func testCountsLungeCycle() {
        var machine = ExerciseStateMachine()
        let events = [standingFrame(), standingFrame(), lungeDepthFrame(), standingFrame()].map {
            machine.consume($0, exercise: .lunge)
        }
        XCTAssertEqual(validCount(events), 1)
    }

    func testLegRaiseAwardsOneSecondAfterStableFrames() {
        var machine = ExerciseStateMachine()
        let events = [0.0, 0.4, 0.9, 1.0].map {
            machine.consume(legRaiseFrame(raised: true, capturedAt: $0), exercise: .legRaise)
        }
        XCTAssertEqual(validCount(events), 1)
    }

    func testPlankAwardsOneSecondAfterStableFrames() {
        var machine = ExerciseStateMachine()
        let events = [0.0, 0.5, 1.0].map {
            machine.consume(plankFrame(capturedAt: $0), exercise: .plank)
        }
        XCTAssertEqual(validCount(events), 1)
    }

    func testTimedHoldResetsWhenFormationBreaks() {
        var machine = ExerciseStateMachine()
        let events = [
            machine.consume(legRaiseFrame(raised: true, capturedAt: 0), exercise: .legRaise),
            machine.consume(legRaiseFrame(raised: false, capturedAt: 0.8), exercise: .legRaise),
            machine.consume(legRaiseFrame(raised: true, capturedAt: 1.1), exercise: .legRaise),
            machine.consume(legRaiseFrame(raised: true, capturedAt: 2.1), exercise: .legRaise)
        ]
        XCTAssertEqual(validCount(events), 1)
    }

    private func validCount(_ events: [SquatEvent]) -> Int {
        events.filter { if case .validRep = $0 { true } else { false } }.count
    }

    private func standingFrame() -> PoseFrameMeasurement {
        frame([
            .leftHip: .init(x: 0.42, y: 0.70), .rightHip: .init(x: 0.58, y: 0.70),
            .leftKnee: .init(x: 0.42, y: 0.50), .rightKnee: .init(x: 0.58, y: 0.50),
            .leftAnkle: .init(x: 0.42, y: 0.30), .rightAnkle: .init(x: 0.58, y: 0.30)
        ])
    }

    private func lungeDepthFrame() -> PoseFrameMeasurement {
        frame([
            .leftHip: .init(x: 0.38, y: 0.62), .rightHip: .init(x: 0.54, y: 0.62),
            .leftKnee: .init(x: 0.38, y: 0.42), .rightKnee: .init(x: 0.54, y: 0.42),
            .leftAnkle: .init(x: 0.58, y: 0.42), .rightAnkle: .init(x: 0.74, y: 0.42)
        ])
    }

    private func legRaiseFrame(raised: Bool, capturedAt: TimeInterval = 0) -> PoseFrameMeasurement {
        frame([
            .leftShoulder: .init(x: 0.18, y: 0.50), .rightShoulder: .init(x: 0.22, y: 0.50),
            .leftHip: .init(x: 0.38, y: 0.50), .rightHip: .init(x: 0.42, y: 0.50),
            .leftKnee: .init(x: raised ? 0.38 : 0.58, y: raised ? 0.70 : 0.50),
            .rightKnee: .init(x: raised ? 0.42 : 0.62, y: raised ? 0.70 : 0.50),
            .leftAnkle: .init(x: raised ? 0.38 : 0.78, y: raised ? 0.90 : 0.50),
            .rightAnkle: .init(x: raised ? 0.42 : 0.82, y: raised ? 0.90 : 0.50)
        ], capturedAt: capturedAt)
    }

    private func plankFrame(capturedAt: TimeInterval = 0) -> PoseFrameMeasurement {
        frame([
            .leftShoulder: .init(x: 0.24, y: 0.56), .rightShoulder: .init(x: 0.24, y: 0.52),
            .leftHip: .init(x: 0.50, y: 0.54), .rightHip: .init(x: 0.50, y: 0.50),
            .leftKnee: .init(x: 0.65, y: 0.52), .rightKnee: .init(x: 0.65, y: 0.48),
            .leftAnkle: .init(x: 0.80, y: 0.50), .rightAnkle: .init(x: 0.80, y: 0.46)
        ], capturedAt: capturedAt)
    }

    private func frame(_ joints: [PoseJoint: CGPoint], capturedAt: TimeInterval = 0) -> PoseFrameMeasurement {
        .init(
            joints: joints,
            squat: .init(
                kneeAngle: 170,
                confidence: 0.92,
                fullBodyVisible: true,
                kneeTrackingScore: 0.9,
                torsoAlignmentScore: 0.9,
                bilateralSymmetryScore: 0.9
            ),
            capturedAt: capturedAt
        )
    }
}
