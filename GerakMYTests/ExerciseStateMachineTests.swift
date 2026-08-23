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

    func testCountsJumpingJackCycle() {
        var machine = ExerciseStateMachine()
        let events = [jumpingJackFrame(open: false), jumpingJackFrame(open: true), jumpingJackFrame(open: false)].map {
            machine.consume($0, exercise: .jumpingJack)
        }
        XCTAssertEqual(validCount(events), 1)
    }

    func testCountsLegRaiseCycle() {
        var machine = ExerciseStateMachine()
        let events = [legRaiseFrame(raised: false), legRaiseFrame(raised: true), legRaiseFrame(raised: false)].map {
            machine.consume($0, exercise: .legRaise)
        }
        XCTAssertEqual(validCount(events), 1)
    }

    func testPlankAwardsOneSecondAfterStableFrames() {
        var machine = ExerciseStateMachine()
        let events = (0..<15).map { _ in machine.consume(plankFrame(), exercise: .plank) }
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

    private func jumpingJackFrame(open: Bool) -> PoseFrameMeasurement {
        frame([
            .neck: .init(x: 0.50, y: 0.82),
            .leftShoulder: .init(x: 0.40, y: 0.72), .rightShoulder: .init(x: 0.60, y: 0.72),
            .leftWrist: .init(x: open ? 0.32 : 0.40, y: open ? 0.94 : 0.50),
            .rightWrist: .init(x: open ? 0.68 : 0.60, y: open ? 0.94 : 0.50),
            .leftAnkle: .init(x: open ? 0.28 : 0.46, y: 0.20),
            .rightAnkle: .init(x: open ? 0.72 : 0.54, y: 0.20)
        ])
    }

    private func legRaiseFrame(raised: Bool) -> PoseFrameMeasurement {
        frame([
            .leftShoulder: .init(x: 0.18, y: 0.50), .rightShoulder: .init(x: 0.22, y: 0.50),
            .leftHip: .init(x: 0.38, y: 0.50), .rightHip: .init(x: 0.42, y: 0.50),
            .leftKnee: .init(x: raised ? 0.38 : 0.58, y: raised ? 0.70 : 0.50),
            .rightKnee: .init(x: raised ? 0.42 : 0.62, y: raised ? 0.70 : 0.50),
            .leftAnkle: .init(x: raised ? 0.38 : 0.78, y: raised ? 0.90 : 0.50),
            .rightAnkle: .init(x: raised ? 0.42 : 0.82, y: raised ? 0.90 : 0.50)
        ])
    }

    private func plankFrame() -> PoseFrameMeasurement {
        frame([
            .leftShoulder: .init(x: 0.24, y: 0.56), .rightShoulder: .init(x: 0.24, y: 0.52),
            .leftHip: .init(x: 0.50, y: 0.54), .rightHip: .init(x: 0.50, y: 0.50),
            .leftKnee: .init(x: 0.65, y: 0.52), .rightKnee: .init(x: 0.65, y: 0.48),
            .leftAnkle: .init(x: 0.80, y: 0.50), .rightAnkle: .init(x: 0.80, y: 0.46)
        ])
    }

    private func frame(_ joints: [PoseJoint: CGPoint]) -> PoseFrameMeasurement {
        .init(
            joints: joints,
            squat: .init(
                kneeAngle: 170,
                confidence: 0.92,
                fullBodyVisible: true,
                kneeTrackingScore: 0.9,
                torsoAlignmentScore: 0.9,
                bilateralSymmetryScore: 0.9
            )
        )
    }
}
