import CoreGraphics
import Foundation

/// Deterministic movement gates built on the 2D joints returned by Apple Vision.
/// Vision detects the landmarks; this state machine remains the rep authority.
struct ExerciseStateMachine {
    private enum Phase {
        case waiting
        case ready
        case active
    }

    private var selectedExercise: ExerciseType?
    private var phase: Phase = .waiting
    private var stableFrames = 0
    private var plankFrames = 0
    private(set) var formScore = 0

    mutating func reset() {
        selectedExercise = nil
        phase = .waiting
        stableFrames = 0
        plankFrames = 0
        formScore = 0
    }

    mutating func consume(_ frame: PoseFrameMeasurement, exercise: ExerciseType) -> SquatEvent {
        if selectedExercise != exercise {
            reset()
            selectedExercise = exercise
        }

        guard frame.squat.confidence >= 0.30 else {
            stableFrames = 0
            return .cue("Move into better light and keep your full body visible")
        }

        switch exercise {
        case .squat:
            return .none
        case .lunge:
            return consumeLunge(frame)
        case .plank:
            return consumePlank(frame)
        case .jumpingJack:
            return consumeJumpingJack(frame)
        case .legRaise:
            return consumeLegRaise(frame)
        }
    }

    private mutating func consumeLunge(_ frame: PoseFrameMeasurement) -> SquatEvent {
        guard
            let leftKnee = frame.angle(.leftHip, .leftKnee, .leftAnkle),
            let rightKnee = frame.angle(.rightHip, .rightKnee, .rightAnkle)
        else { return .cue("Turn side-on and keep both legs in frame") }

        let standing = leftKnee >= 150 && rightKnee >= 150
        let atDepth = min(leftKnee, rightKnee) <= 105 && max(leftKnee, rightKnee) <= 145
        formScore = Int(max(0, min(100, 100 - abs(min(leftKnee, rightKnee) - 92) * 0.7)))

        switch phase {
        case .waiting:
            if standing {
                stableFrames += 1
                if stableFrames >= 2 {
                    phase = .ready
                    stableFrames = 0
                    return .cue("Ready — step into a split stance")
                }
            } else {
                stableFrames = 0
            }
        case .ready:
            if atDepth {
                phase = .active
                return .cue("Good depth — drive through your front foot")
            }
        case .active:
            if standing {
                phase = .ready
                return .validRep(formScore: max(75, formScore))
            }
        }
        return .none
    }

    private mutating func consumeJumpingJack(_ frame: PoseFrameMeasurement) -> SquatEvent {
        guard
            let leftWrist = frame.joints[.leftWrist],
            let rightWrist = frame.joints[.rightWrist],
            let leftShoulder = frame.joints[.leftShoulder],
            let rightShoulder = frame.joints[.rightShoulder],
            let leftAnkle = frame.joints[.leftAnkle],
            let rightAnkle = frame.joints[.rightAnkle],
            let neck = frame.joints[.neck]
        else { return .cue("Face the camera with both hands and feet visible") }

        let shoulderWidth = max(0.04, abs(leftShoulder.x - rightShoulder.x))
        let footSpread = abs(leftAnkle.x - rightAnkle.x)
        let handsDown = leftWrist.y < leftShoulder.y && rightWrist.y < rightShoulder.y
        let handsUp = leftWrist.y > neck.y && rightWrist.y > neck.y
        let closed = handsDown && footSpread < shoulderWidth * 1.65
        let open = handsUp && footSpread > shoulderWidth * 1.55
        formScore = open ? min(100, Int(78 + footSpread / shoulderWidth * 8)) : 80

        switch phase {
        case .waiting:
            if closed {
                phase = .ready
                return .cue("Ready — jump feet apart and raise both hands")
            }
        case .ready:
            if open {
                phase = .active
                return .cue("Hands high — return with control")
            }
        case .active:
            if closed {
                phase = .ready
                return .validRep(formScore: formScore)
            }
        }
        return .none
    }

    private mutating func consumeLegRaise(_ frame: PoseFrameMeasurement) -> SquatEvent {
        guard
            let shoulders = frame.midpoint(.leftShoulder, .rightShoulder),
            let hips = frame.midpoint(.leftHip, .rightHip),
            let ankles = frame.midpoint(.leftAnkle, .rightAnkle),
            let leftKnee = frame.angle(.leftHip, .leftKnee, .leftAnkle),
            let rightKnee = frame.angle(.rightHip, .rightKnee, .rightAnkle)
        else { return .cue("Lie side-on and keep shoulders, hips and feet visible") }

        let torsoLength = max(0.08, distance(shoulders, hips))
        let legsStraight = leftKnee >= 150 && rightKnee >= 150
        let down = abs(ankles.y - hips.y) < torsoLength * 0.65
        let raised = ankles.y > hips.y + torsoLength * 0.75 && legsStraight
        formScore = legsStraight ? 92 : 58

        if !legsStraight { return .cue("Straighten both knees and keep your legs together") }
        switch phase {
        case .waiting:
            if down {
                phase = .ready
                return .cue("Ready — raise both legs together")
            }
        case .ready:
            if raised {
                phase = .active
                return .cue("Good height — lower slowly")
            }
        case .active:
            if down {
                phase = .ready
                return .validRep(formScore: formScore)
            }
        }
        return .none
    }

    private mutating func consumePlank(_ frame: PoseFrameMeasurement) -> SquatEvent {
        guard
            let shoulders = frame.midpoint(.leftShoulder, .rightShoulder),
            let hips = frame.midpoint(.leftHip, .rightHip),
            let ankles = frame.midpoint(.leftAnkle, .rightAnkle),
            let bodyAngle = angle(shoulders, hips, ankles),
            let leftKnee = frame.angle(.leftHip, .leftKnee, .leftAnkle),
            let rightKnee = frame.angle(.rightHip, .rightKnee, .rightAnkle)
        else { return .cue("Turn side-on and keep shoulders, hips and ankles visible") }

        let bodyLength = max(0.10, distance(shoulders, ankles))
        let horizontal = abs(shoulders.y - ankles.y) < bodyLength * 0.38
        let straight = bodyAngle >= 158 && leftKnee >= 150 && rightKnee >= 150
        formScore = Int(max(0, min(100, 100 - abs(180 - bodyAngle) * 1.4)))

        guard horizontal && straight else {
            plankFrames = 0
            return .cue("Straighten your plank — keep hips in line with shoulders")
        }

        plankFrames += 1
        if plankFrames >= 15 {
            plankFrames = 0
            return .validRep(formScore: max(75, formScore))
        }
        return .cue("Good plank — hold steady")
    }

    private func distance(_ a: CGPoint, _ b: CGPoint) -> Double {
        hypot(Double(a.x - b.x), Double(a.y - b.y))
    }

    private func angle(_ a: CGPoint, _ b: CGPoint, _ c: CGPoint) -> Double? {
        let ba = CGVector(dx: a.x - b.x, dy: a.y - b.y)
        let bc = CGVector(dx: c.x - b.x, dy: c.y - b.y)
        let denominator = hypot(ba.dx, ba.dy) * hypot(bc.dx, bc.dy)
        guard denominator > 0 else { return nil }
        let cosine = max(-1, min(1, (ba.dx * bc.dx + ba.dy * bc.dy) / denominator))
        return acos(cosine) * 180 / .pi
    }
}
