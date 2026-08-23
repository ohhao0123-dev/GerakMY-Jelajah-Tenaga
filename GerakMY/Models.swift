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
    let localName: String
    let state: String
    let city: String
    let coordinate: CLLocationCoordinate2D
    let targetReps: Int
    let unlockEnergy: Int
    let systemImage: String
    let description: String
    let imageName: String
    let imageAttribution: String

    static func == (lhs: LandmarkMission, rhs: LandmarkMission) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

extension LandmarkMission {
    static let malaysiaTrail: [LandmarkMission] = [
        .init(id: "dataran", name: "Dataran Merdeka", localName: "Merdeka Square", state: "W.P. Kuala Lumpur", city: "Kuala Lumpur", coordinate: .init(latitude: 3.1490, longitude: 101.6937), targetReps: 12, unlockEnergy: 0, systemImage: "building.columns.fill", description: "The historic square associated with Malaya's independence in 1957, surrounded by colonial-era architecture and national celebration spaces.", imageName: "LandmarkDataran", imageAttribution: "Haakon S. Krohn / Wikimedia Commons · CC BY-SA 3.0"),
        .init(id: "petronas", name: "PETRONAS Twin Towers", localName: "Menara Berkembar PETRONAS", state: "W.P. Kuala Lumpur", city: "Kuala Lumpur", coordinate: .init(latitude: 3.1579, longitude: 101.7116), targetReps: 14, unlockEnergy: 120, systemImage: "building.2.crop.circle.fill", description: "Malaysia's iconic twin skyscrapers, recognised for their Islamic-inspired design and double-deck Skybridge.", imageName: "LandmarkPetronas", imageAttribution: "Salmiah La Suma / Wikimedia Commons · CC BY-SA 4.0"),
        .init(id: "stadthuys", name: "The Stadthuys", localName: "Stadthuys Melaka", state: "Melaka", city: "Melaka City", coordinate: .init(latitude: 2.1944, longitude: 102.2497), targetReps: 14, unlockEnergy: 240, systemImage: "building.2.fill", description: "The iconic red Dutch colonial building in Melaka's historic centre, once a town hall and governor's residence.", imageName: "LandmarkStadthuys", imageAttribution: "Philip Nalangan / Wikimedia Commons · CC BY 4.0"),
        .init(id: "penang", name: "Penang Hill", localName: "Bukit Bendera", state: "Pulau Pinang", city: "Air Itam", coordinate: .init(latitude: 5.4243, longitude: 100.2686), targetReps: 16, unlockEnergy: 380, systemImage: "cablecar.fill", description: "A hill resort overlooking George Town, known for its funicular railway, rainforest, heritage buildings and panoramic views.", imageName: "LandmarkPenang", imageAttribution: "Sabrinakhanpoly / Wikimedia Commons · CC BY-SA 4.0"),
        .init(id: "kinabalu", name: "Mount Kinabalu", localName: "Gunung Kinabalu", state: "Sabah", city: "Ranau", coordinate: .init(latitude: 6.0750, longitude: 116.5588), targetReps: 18, unlockEnergy: 540, systemImage: "mountain.2.fill", description: "Malaysia's highest mountain at about 4,095 metres, within a UNESCO World Heritage park celebrated for exceptional biodiversity.", imageName: "LandmarkKinabalu", imageAttribution: "Kallerna / Wikimedia Commons · CC BY-SA 4.0"),
        .init(id: "kuching", name: "Kuching Waterfront", localName: "Kuching Waterfront", state: "Sarawak", city: "Kuching", coordinate: .init(latitude: 1.5584, longitude: 110.3474), targetReps: 20, unlockEnergy: 720, systemImage: "water.waves", description: "A Sarawak River promenade with heritage streetscapes, local food and views toward the Darul Hana Bridge and State Assembly building.", imageName: "LandmarkKuching", imageAttribution: "Fabio Achilli / Wikimedia Commons · CC BY 2.0")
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
    let imageName: String
}

extension RewardBadge {
    static let catalogue: [RewardBadge] = [
        .init(id: "dataran", name: "Merdeka Mover", subtitle: "Restore Dataran Merdeka", systemImage: "flag.fill", colorName: "red"),
        .init(id: "petronas", name: "Twin Tower Drive", subtitle: "Restore the PETRONAS Twin Towers", systemImage: "building.2.crop.circle.fill", colorName: "blue"),
        .init(id: "stadthuys", name: "Melaka Momentum", subtitle: "Restore Stadthuys", systemImage: "building.2.fill", colorName: "orange"),
        .init(id: "penang", name: "Hill Climber", subtitle: "Restore Penang Hill", systemImage: "cablecar.fill", colorName: "green"),
        .init(id: "kinabalu", name: "Kinabalu Strong", subtitle: "Restore Mount Kinabalu", systemImage: "mountain.2.fill", colorName: "blue"),
        .init(id: "kuching", name: "Borneo Flow", subtitle: "Restore Kuching Waterfront", systemImage: "water.waves", colorName: "teal")
    ]
}

extension OutfitItem {
    static let catalogue: [OutfitItem] = [
        .init(id: "batik", name: "Batik Merah", price: 0, imageName: "Avatar01"),
        .init(id: "kurung", name: "Kurung Putih", price: 30, imageName: "Avatar02"),
        .init(id: "songket", name: "Songket Diraja", price: 55, imageName: "Avatar03"),
        .init(id: "borneo", name: "Borneo Warrior", price: 90, imageName: "Avatar04"),
        .init(id: "heritage", name: "Heritage Hitam", price: 45, imageName: "Avatar05"),
        .init(id: "cheongsam", name: "Cheongsam Bunga", price: 60, imageName: "Avatar06"),
        .init(id: "sari", name: "Sari Biru", price: 60, imageName: "Avatar07"),
        .init(id: "kebaya", name: "Kebaya Coklat", price: 65, imageName: "Avatar08"),
        .init(id: "tenun", name: "Tenun Emas", price: 75, imageName: "Avatar09"),
        .init(id: "mahkota", name: "Mahkota Perak", price: 100, imageName: "Avatar10"),
        .init(id: "rimba", name: "Rimba Borneo", price: 120, imageName: "AvatarHero")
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
    var powerPoints = 45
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
        } else if powerPoints >= item.price {
            powerPoints -= item.price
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
            powerPoints += 25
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
