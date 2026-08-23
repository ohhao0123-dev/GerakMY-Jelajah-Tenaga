import CoreLocation
import CoreGraphics
import Foundation
import Observation

enum AppTab: Hashable {
    case map
    case progress
    case community
    case impact
}

struct LandmarkMission: Identifiable, Hashable {
    let id: String
    let name: String
    let state: String
    let coordinate: CLLocationCoordinate2D
    let targetReps: Int
    let unlockEnergy: Int
    let systemImage: String

    static func == (lhs: LandmarkMission, rhs: LandmarkMission) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

extension LandmarkMission {
    static let malaysiaTrail: [LandmarkMission] = [
        .init(id: "dataran", name: "Dataran Merdeka", state: "W.P. Kuala Lumpur", coordinate: .init(latitude: 3.1487, longitude: 101.6937), targetReps: 12, unlockEnergy: 0, systemImage: "building.columns.fill"),
        .init(id: "stadthuys", name: "Stadthuys", state: "Melaka", coordinate: .init(latitude: 2.1944, longitude: 102.2491), targetReps: 14, unlockEnergy: 120, systemImage: "building.2.fill"),
        .init(id: "penang", name: "Penang Hill", state: "Pulau Pinang", coordinate: .init(latitude: 5.4088, longitude: 100.2771), targetReps: 16, unlockEnergy: 260, systemImage: "cablecar.fill"),
        .init(id: "kinabalu", name: "Mount Kinabalu", state: "Sabah", coordinate: .init(latitude: 6.0753, longitude: 116.5582), targetReps: 18, unlockEnergy: 420, systemImage: "mountain.2.fill"),
        .init(id: "kuching", name: "Kuching Waterfront", state: "Sarawak", coordinate: .init(latitude: 1.5583, longitude: 110.3436), targetReps: 20, unlockEnergy: 600, systemImage: "water.waves")
    ]
}

enum PoseJoint: String, CaseIterable, Hashable, Sendable {
    case neck, root
    case leftShoulder, rightShoulder
    case leftElbow, rightElbow
    case leftWrist, rightWrist
    case leftHip, rightHip
    case leftKnee, rightKnee
    case leftAnkle, rightAnkle
}

enum ExerciseType: String, CaseIterable, Identifiable, Sendable {
    case squat
    case lunge
    case plank
    case legRaise

    var id: Self { self }

    var title: String {
        switch self {
        case .squat: "Squat"
        case .lunge: "Lunge"
        case .plank: "Plank"
        case .legRaise: "Leg Raise"
        }
    }

    var instruction: String {
        switch self {
        case .squat: "Feet shoulder-width apart · chest tall"
        case .lunge: "Split stance · lower both knees with control"
        case .plank: "Shoulders, hips and ankles in one straight line"
        case .legRaise: "Lie side-on · hold both legs raised and straight"
        }
    }

    var systemImage: String {
        switch self {
        case .squat: "figure.strengthtraining.traditional"
        case .lunge: "figure.step.training"
        case .plank: "figure.core.training"
        case .legRaise: "figure.cooldown"
        }
    }

    var referenceImageName: String {
        switch self {
        case .squat: "Squat"
        case .lunge: "Lunge"
        case .plank: "Plank"
        case .legRaise: "LegRaise"
        }
    }

    var isTimed: Bool { self == .plank || self == .legRaise }
    var metricLabel: String { isTimed ? "DURATION" : "VALID REPS" }
}

struct SquatMeasurement: Sendable {
    let kneeAngle: Double
    let confidence: Double
    let fullBodyVisible: Bool
    let kneeTrackingScore: Double
    let torsoAlignmentScore: Double
    let bilateralSymmetryScore: Double

    var biomechanicalFormScore: Int {
        let weighted = confidence * 0.20
            + kneeTrackingScore * 0.30
            + torsoAlignmentScore * 0.25
            + bilateralSymmetryScore * 0.25
        return Int((max(0, min(1, weighted)) * 100).rounded())
    }
}

struct PoseFrameMeasurement: Sendable {
    let joints: [PoseJoint: CGPoint]
    let squat: SquatMeasurement
    let capturedAt: TimeInterval

    init(
        joints: [PoseJoint: CGPoint],
        squat: SquatMeasurement,
        capturedAt: TimeInterval = ProcessInfo.processInfo.systemUptime
    ) {
        self.joints = joints
        self.squat = squat
        self.capturedAt = capturedAt
    }

    func angle(_ first: PoseJoint, _ vertex: PoseJoint, _ third: PoseJoint) -> Double? {
        guard let a = joints[first], let b = joints[vertex], let c = joints[third] else { return nil }
        let ba = CGVector(dx: a.x - b.x, dy: a.y - b.y)
        let bc = CGVector(dx: c.x - b.x, dy: c.y - b.y)
        let denominator = hypot(ba.dx, ba.dy) * hypot(bc.dx, bc.dy)
        guard denominator > 0 else { return nil }
        let cosine = max(-1, min(1, (ba.dx * bc.dx + ba.dy * bc.dy) / denominator))
        return acos(cosine) * 180 / .pi
    }

    func midpoint(_ first: PoseJoint, _ second: PoseJoint) -> CGPoint? {
        guard let a = joints[first], let b = joints[second] else { return nil }
        return CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
    }
}

struct MovementEvent: Identifiable, Hashable {
    let id: String
    let title: String
    let venue: String
    let distance: String
    let dateLabel: String
    let participants: Int
    let capacity: Int
    let systemImage: String
}

struct RewardBadge: Identifiable, Hashable {
    let id: String
    let name: String
    let subtitle: String
    let systemImage: String
    let colorName: String
}

struct OutfitItem: Identifiable, Hashable {
    let id: String
    let name: String
    let price: Int
    let systemImage: String
}

extension RewardBadge {
    static let catalogue: [RewardBadge] = [
        .init(id: "dataran", name: "Merdeka Mover", subtitle: "Restore Dataran Merdeka", systemImage: "flag.fill", colorName: "red"),
        .init(id: "stadthuys", name: "Melaka Momentum", subtitle: "Restore Stadthuys", systemImage: "building.2.fill", colorName: "orange"),
        .init(id: "penang", name: "Hill Climber", subtitle: "Restore Penang Hill", systemImage: "cablecar.fill", colorName: "green"),
        .init(id: "kinabalu", name: "Kinabalu Strong", subtitle: "Restore Mount Kinabalu", systemImage: "mountain.2.fill", colorName: "blue"),
        .init(id: "kuching", name: "Borneo Flow", subtitle: "Restore Kuching Waterfront", systemImage: "water.waves", colorName: "teal")
    ]
}

extension OutfitItem {
    static let catalogue: [OutfitItem] = [
        .init(id: "batik", name: "Batik Active Tee", price: 30, systemImage: "tshirt.fill"),
        .init(id: "hibiscus", name: "Bunga Raya Band", price: 45, systemImage: "camera.macro"),
        .init(id: "songket", name: "Songket Sash", price: 70, systemImage: "rectangle.portrait.fill"),
        .init(id: "wau", name: "Wau Bulan Cape", price: 100, systemImage: "wind")
    ]
}

@MainActor
@Observable
final class AppModel {
    var selectedTab: AppTab = .map
    var selectedState = "Selangor"
    var totalEnergy = 70
    var xp = 360
    var streakDays = 4
    var weeklyActiveMinutes = 18
    var wauTokens = 45
    var currentMission: LandmarkMission?
    var currentReps = 0
    var currentFormScore = 0
    var coachCue = "Stand tall and show your full body"
    var activeExercise: ExerciseType = .squat
    var missionComplete = false
    var missionStartedAt: Date?
    var completedMissionIDs: Set<String> = []
    var earnedBadgeIDs: Set<String> = []
    var ownedOutfitIDs: Set<String> = ["batik"]
    var equippedOutfitID = "batik"
    var joinedEventIDs: Set<String> = []
    var checkInDates: [Date] = AppModel.seedCheckIns()
    private var squatMachine = SquatStateMachine()
    private var exerciseMachine = ExerciseStateMachine()

    var currentTarget: Int { currentMission?.targetReps ?? 12 }
    var missionProgress: Double { min(1, Double(currentReps) / Double(max(currentTarget, 1))) }

    func isUnlocked(_ mission: LandmarkMission) -> Bool {
        totalEnergy >= mission.unlockEnergy
    }

    func begin(_ mission: LandmarkMission) {
        currentMission = mission
        activeExercise = .squat
        currentReps = 0
        currentFormScore = 0
        coachCue = "Stand tall and show your full body"
        missionComplete = false
        missionStartedAt = .now
        squatMachine.reset()
        exerciseMachine.reset()
    }

    func process(_ frame: PoseFrameMeasurement) {
        let event: SquatEvent
        if activeExercise == .squat {
            event = squatMachine.consume(frame.squat)
        } else {
            event = exerciseMachine.consume(frame, exercise: activeExercise)
        }
        currentFormScore = activeExercise == .squat
            ? frame.squat.biomechanicalFormScore
            : exerciseMachine.formScore
        switch event {
        case .none:
            break
        case .cue(let message):
            coachCue = message
        case .validRep(let formScore):
            recordRep(formScore: formScore)
        }
    }

    func selectExercise(_ exercise: ExerciseType) {
        activeExercise = exercise
        squatMachine.reset()
        exerciseMachine.reset()
        coachCue = exercise.instruction
        currentFormScore = 0
    }

    func simulateRep() {
        recordRep(formScore: 92)
    }

    func purchaseOrEquip(_ item: OutfitItem) {
        if ownedOutfitIDs.contains(item.id) {
            equippedOutfitID = item.id
        } else if wauTokens >= item.price {
            wauTokens -= item.price
            ownedOutfitIDs.insert(item.id)
            equippedOutfitID = item.id
        }
    }

    func toggleEvent(_ event: MovementEvent) {
        if joinedEventIDs.contains(event.id) {
            joinedEventIDs.remove(event.id)
        } else {
            joinedEventIDs.insert(event.id)
        }
    }

    private func recordRep(formScore: Int) {
        guard !missionComplete else { return }
        currentReps += 1
        currentFormScore = formScore
        totalEnergy += 10
        xp += 10
        let successNoun = activeExercise.isTimed ? "hold second" : "valid rep"
        coachCue = currentReps < currentTarget
            ? "\(successNoun.capitalized) — \(currentTarget - currentReps) remaining"
            : "Landmark powered up!"
        if currentReps >= currentTarget {
            missionComplete = true
            if let id = currentMission?.id {
                completedMissionIDs.insert(id)
                earnedBadgeIDs.insert(id)
            }
            wauTokens += 25
            let today = Calendar.current.startOfDay(for: .now)
            if !checkInDates.contains(where: { Calendar.current.isDate($0, inSameDayAs: today) }) {
                checkInDates.append(today)
            }
            weeklyActiveMinutes += 1
        }
    }

    private static func seedCheckIns() -> [Date] {
        let calendar = Calendar.current
        return [1, 3, 5, 8, 11, 15].compactMap { calendar.date(byAdding: .day, value: -$0, to: .now) }
    }
}
