import Foundation

enum SquatEvent: Equatable {
    case none
    case cue(String)
    case validRep(formScore: Int)
}

struct SquatStateMachine {
    enum Phase: Equatable {
        case waitingForStanding
        case standing
        case descending
        case atDepth
        case rising
    }

    private(set) var phase: Phase = .waitingForStanding
    private var stableFrames = 0
    private var cooldownFrames = 0
    private var depthReached = false
    private var formSamples: [Double] = []

    // Vision confidence naturally dips at the ankles while a person is moving.
    // The six required lower-body landmarks and bilateral gates provide the
    // safety check, so rejecting every frame below a 0.70 average was too strict.
    private let minimumConfidence = 0.35
    private let standingAngle = 160.0
    private let depthAngle = 100.0
    private let requiredStableFrames = 2

    mutating func reset() {
        phase = .waitingForStanding
        stableFrames = 0
        cooldownFrames = 0
        depthReached = false
        formSamples = []
    }

    mutating func consume(_ measurement: SquatMeasurement) -> SquatEvent {
        if cooldownFrames > 0 { cooldownFrames -= 1 }

        guard measurement.fullBodyVisible else {
            stableFrames = 0
            return .cue("Step back until your hips, knees and ankles are visible")
        }
        guard measurement.confidence >= minimumConfidence else {
            stableFrames = 0
            return .cue("Hold still — improving pose confidence")
        }
        guard measurement.kneeTrackingScore >= 0.58 else {
            return .cue("Keep your knees tracking over your toes")
        }
        guard measurement.torsoAlignmentScore >= 0.55 else {
            return .cue("Keep your torso tall and centred")
        }
        guard measurement.bilateralSymmetryScore >= 0.55 else {
            return .cue("Balance your weight evenly between both legs")
        }

        formSamples.append(Double(measurement.biomechanicalFormScore) / 100)
        if formSamples.count > 30 { formSamples.removeFirst() }

        switch phase {
        case .waitingForStanding:
            if measurement.kneeAngle >= standingAngle {
                stableFrames += 1
                if stableFrames >= requiredStableFrames {
                    phase = .standing
                    stableFrames = 0
                    return .cue("Ready — lower with control")
                }
            } else {
                stableFrames = 0
            }

        case .standing:
            if measurement.kneeAngle < 148 {
                phase = .descending
                stableFrames = 0
                depthReached = false
                formSamples.removeAll(keepingCapacity: true)
                return .cue("Keep your chest tall")
            }

        case .descending:
            if measurement.kneeAngle <= depthAngle {
                stableFrames += 1
                if stableFrames >= requiredStableFrames {
                    phase = .atDepth
                    depthReached = true
                    stableFrames = 0
                    return .cue("Good depth — drive through your feet")
                }
            } else if measurement.kneeAngle >= standingAngle {
                phase = .standing
                return .cue("Go slightly lower for a valid rep")
            } else {
                stableFrames = 0
            }

        case .atDepth:
            if measurement.kneeAngle > 118 {
                phase = .rising
                stableFrames = 0
            }

        case .rising:
            if measurement.kneeAngle >= standingAngle {
                stableFrames += 1
                if stableFrames >= requiredStableFrames {
                    phase = .standing
                    stableFrames = 0
                    guard depthReached, cooldownFrames == 0 else { return .none }
                    depthReached = false
                    cooldownFrames = 5
                    let mean = formSamples.isEmpty ? 0.8 : formSamples.reduce(0, +) / Double(formSamples.count)
                    formSamples.removeAll(keepingCapacity: true)
                    return .validRep(formScore: Int((mean * 100).rounded()))
                }
            } else if measurement.kneeAngle <= depthAngle {
                phase = .atDepth
                stableFrames = 0
            } else {
                stableFrames = 0
            }
        }

        return .none
    }
}
