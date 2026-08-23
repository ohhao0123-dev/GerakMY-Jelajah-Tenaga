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
    private var holdStartedAt: TimeInterval?
    private var awardedHoldSeconds = 0
    private(set) var formScore = 0

    mutating func reset() {
        selectedExercise = nil
        phase = .waiting
        stableFrames = 0
        holdStartedAt = nil
        awardedHoldSeconds = 0
        formScore = 0
    }

    mutating func consume(_ frame: PoseFrameMeasurement, exercise: ExerciseType) -> SquatEvent {
        if selectedExercise != exercise {
            reset()
            selectedExercise = exercise
        }

        guard frame.squat.confidence >= 0.30 else {
            stableFrames = 0
            resetHoldTimer()
            return .cue("Move into better light and keep your full body visible")
        }

        switch exercise {
        case .squat:
            return .none
        case .lunge:
            return consumeLunge(frame)
        case .plank:
            return consumePlank(frame)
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

    private mutating func consumeLegRaise(_ frame: PoseFrameMeasurement) -> SquatEvent {
        guard
            let shoulders = frame.midpoint(.leftShoulder, .rightShoulder),
            let hips = frame.midpoint(.leftHip, .rightHip),
            let ankles = frame.midpoint(.leftAnkle, .rightAnkle),
            let leftKnee = frame.angle(.leftHip, .leftKnee, .leftAnkle),
            let rightKnee = frame.angle(.rightHip, .rightKnee, .rightAnkle)
        else {
            resetHoldTimer()
            return .cue("Lie side-on and keep shoulders, hips and feet visible")
        }

        let torsoLength = max(0.08, distance(shoulders, hips))
        let legsStraight = leftKnee >= 150 && rightKnee >= 150
        let raised = ankles.y > hips.y + torsoLength * 0.75 && legsStraight
        formScore = legsStraight ? 92 : 58

        guard raised else {
            resetHoldTimer()
            return .cue(legsStraight
                ? "Raise both legs higher and hold the position"
                : "Straighten both knees and keep your legs together")
        }

        return consumeHold(at: frame.capturedAt, formScore: formScore, cue: "Good leg raise — hold steady")
    }

    private mutating func consumePlank(_ frame: PoseFrameMeasurement) -> SquatEvent {
        guard
            let shoulders = frame.midpoint(.leftShoulder, .rightShoulder),
            let hips = frame.midpoint(.leftHip, .rightHip),
            let ankles = frame.midpoint(.leftAnkle, .rightAnkle),
            let bodyAngle = angle(shoulders, hips, ankles),
            let leftKnee = frame.angle(.leftHip, .leftKnee, .leftAnkle),
            let rightKnee = frame.angle(.rightHip, .rightKnee, .rightAnkle)
        else {
            resetHoldTimer()
            return .cue("Turn side-on and keep shoulders, hips and ankles visible")
        }

        let bodyLength = max(0.10, distance(shoulders, ankles))
        let horizontal = abs(shoulders.y - ankles.y) < bodyLength * 0.38
        let straight = bodyAngle >= 158 && leftKnee >= 150 && rightKnee >= 150
        formScore = Int(max(0, min(100, 100 - abs(180 - bodyAngle) * 1.4)))

        guard horizontal && straight else {
            resetHoldTimer()
            return .cue("Straighten your plank — keep hips in line with shoulders")
        }

        return consumeHold(at: frame.capturedAt, formScore: max(75, formScore), cue: "Good plank — hold steady")
    }

    private mutating func consumeHold(at time: TimeInterval, formScore: Int, cue: String) -> SquatEvent {
        if holdStartedAt == nil {
            holdStartedAt = time
            awardedHoldSeconds = 0
        }
        guard let holdStartedAt else { return .cue(cue) }
        let elapsedSeconds = max(0, Int((time - holdStartedAt).rounded(.down)))
        if elapsedSeconds > awardedHoldSeconds {
            awardedHoldSeconds += 1
            return .validRep(formScore: formScore)
        }
        return .cue(cue)
    }

    private mutating func resetHoldTimer() {
        holdStartedAt = nil
        awardedHoldSeconds = 0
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
