import CoreLocation
import Foundation
import Observation

enum AppTab: Hashable {
    case map
    case progress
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

enum PoseJoint: String, CaseIterable, Hashable {
    case neck, root
    case leftShoulder, rightShoulder
    case leftHip, rightHip
    case leftKnee, rightKnee
    case leftAnkle, rightAnkle
}

struct SquatMeasurement: Sendable {
    let kneeAngle: Double
    let confidence: Double
    let fullBodyVisible: Bool
    let kneeTrackingScore: Double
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
    var currentMission: LandmarkMission?
    var currentReps = 0
    var currentFormScore = 0
    var coachCue = "Stand tall and show your full body"
    var missionComplete = false
    var missionStartedAt: Date?
    var completedMissionIDs: Set<String> = []
    private var squatMachine = SquatStateMachine()

    var currentTarget: Int { currentMission?.targetReps ?? 12 }
    var missionProgress: Double { min(1, Double(currentReps) / Double(max(currentTarget, 1))) }

    func isUnlocked(_ mission: LandmarkMission) -> Bool {
        totalEnergy >= mission.unlockEnergy
    }

    func begin(_ mission: LandmarkMission) {
        currentMission = mission
        currentReps = 0
        currentFormScore = 0
        coachCue = "Stand tall and show your full body"
        missionComplete = false
        missionStartedAt = .now
        squatMachine.reset()
    }

    func process(_ measurement: SquatMeasurement) {
        let event = squatMachine.consume(measurement)
        currentFormScore = Int((measurement.confidence * 100).rounded())
        switch event {
        case .none:
            break
        case .cue(let message):
            coachCue = message
        case .validRep(let formScore):
            recordRep(formScore: formScore)
        }
    }

    func simulateRep() {
        let sequence: [Double] = [168, 166, 160, 138, 118, 98, 94, 96, 122, 148, 162, 168, 170]
        for angle in sequence {
            process(.init(kneeAngle: angle, confidence: 0.92, fullBodyVisible: true, kneeTrackingScore: 0.91))
        }
    }

    private func recordRep(formScore: Int) {
        guard !missionComplete else { return }
        currentReps += 1
        currentFormScore = formScore
        totalEnergy += 10
        xp += 10
        coachCue = currentReps < currentTarget ? "Valid rep — \(currentTarget - currentReps) remaining" : "Landmark powered up!"
        if currentReps >= currentTarget {
            missionComplete = true
            if let id = currentMission?.id { completedMissionIDs.insert(id) }
            weeklyActiveMinutes += 1
        }
    }
}
