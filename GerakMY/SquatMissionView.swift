import SwiftUI
import UIKit

struct SquatMissionView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var model: AppModel
    let mission: LandmarkMission

    @State private var camera = PoseCameraService()
    @State private var demoMode = false
    @State private var secondsRemaining = 60
    @State private var showResult = false

    var body: some View {
        ZStack {
            GerakTheme.ink.ignoresSafeArea()

            VStack(spacing: 0) {
                missionHeader
                cameraStage
                feedbackPanel
                controlPanel
            }
        }
        .task {
            camera.onMeasurement = { measurement in
                model.process(measurement)
            }
            let outcome = await camera.requestAndStart()
            if outcome != .running { demoMode = true }
        }
        .task {
            while secondsRemaining > 0, !model.missionComplete {
                try? await Task.sleep(for: .seconds(1))
                secondsRemaining -= 1
            }
            if secondsRemaining == 0 { showResult = true }
        }
        .onChange(of: model.missionComplete) { _, isComplete in
            if isComplete { complete() }
        }
        .onDisappear { camera.stop() }
        .sheet(isPresented: $showResult) {
            MissionResultView(model: model, mission: mission) {
                model.currentMission = nil
                dismiss()
            }
            .interactiveDismissDisabled()
        }
    }

    private var missionHeader: some View {
        HStack {
            Button {
                model.currentMission = nil
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.headline.weight(.bold))
                    .frame(width: 40, height: 40)
                    .background(.white.opacity(0.10))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .accessibilityLabel("Exit mission")

            Spacer()
            VStack(spacing: 0) {
                Text("\(secondsRemaining)")
                    .font(.title.bold().monospacedDigit())
                Text("SECONDS")
                    .font(.caption2.weight(.black))
                    .foregroundStyle(.secondary)
            }
            Spacer()

            Button {
                demoMode.toggle()
            } label: {
                Text(demoMode ? "DEMO" : "LIVE")
                    .font(.caption.weight(.black))
                    .frame(width: 54, height: 40)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(demoMode ? GerakTheme.gold : GerakTheme.forest, lineWidth: 2))
            }
            .accessibilityLabel("Switch between live camera and demonstration sensor")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .foregroundStyle(.white)
    }

    private var cameraStage: some View {
        ZStack {
            if demoMode || camera.authorizationDenied || camera.cameraUnavailable {
                PowerUpLandmarkView(progress: model.missionProgress)
            } else {
                CameraPreview(session: camera.session)
                PoseSkeletonOverlay(joints: camera.latestJoints)
            }

            CameraFrameCorners()

            VStack {
                if !demoMode {
                    HStack(spacing: 7) {
                        Circle()
                            .fill(camera.trackingReady ? GerakTheme.forest : GerakTheme.gold)
                            .frame(width: 9, height: 9)
                        Text(camera.trackingMessage)
                            .font(.caption.weight(.bold))
                            .lineLimit(2)
                        Spacer()
                        Text("\(camera.trackedJointCount)/10 joints")
                            .font(.caption2.monospacedDigit().weight(.bold))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(.black.opacity(0.72))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .padding(12)
                }
                Spacer()
                if demoMode {
                    Text(camera.cameraUnavailable ? "No camera device · demo sensor" : "Simulator-safe demo sensor")
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(.black.opacity(0.72))
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                        .padding(.bottom, 10)
                }
            }
        }
        .frame(maxHeight: .infinity)
        .clipped()
        .accessibilityLabel(demoMode ? "Animated Dataran Merdeka power-up" : "Live camera pose tracker")
    }

    private var feedbackPanel: some View {
        HStack(spacing: 11) {
            Image(systemName: model.coachCue.contains("Valid") ? "checkmark.circle.fill" : "figure.strengthtraining.traditional")
                .font(.title2)
                .foregroundStyle(model.coachCue.contains("Valid") ? GerakTheme.forest : GerakTheme.gold)
            VStack(alignment: .leading, spacing: 2) {
                Text(!demoMode && !camera.trackingReady ? camera.trackingMessage : model.coachCue)
                    .font(.subheadline.weight(.bold))
                    .lineLimit(2)
                Text("Vision runs on-device; raw video is never uploaded")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(12)
        .background(Color.black.opacity(0.56))
        .overlay(Rectangle().stroke(.white.opacity(0.16)))
        .padding(.horizontal, 16)
        .padding(.top, 10)
    }

    private var controlPanel: some View {
        VStack(spacing: 12) {
            HStack(spacing: 0) {
                MissionMetric(label: "VALID REPS", value: "\(model.currentReps)/\(model.currentTarget)")
                MissionMetric(label: "TENAGA", value: "+\(model.currentReps * 10)")
                MissionMetric(label: "FORM", value: model.currentFormScore == 0 ? "—" : "\(model.currentFormScore)%")
            }
            .background(.white.opacity(0.06))
            .overlay(Rectangle().stroke(.white.opacity(0.18)))

            if demoMode {
                Button {
                    withAnimation { model.simulateRep() }
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                } label: {
                    VStack(spacing: 2) {
                        Text("Simulate squat")
                        Text("Use this on Simulator or during pitch recovery")
                            .font(.caption2.weight(.medium))
                            .opacity(0.68)
                    }
                }
                .buttonStyle(GoldButtonStyle())
            } else {
                ProgressView(value: model.missionProgress)
                    .tint(GerakTheme.gold)
                    .accessibilityLabel("Mission progress")
            }
        }
        .padding(16)
        .foregroundStyle(.white)
    }

    private func complete() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(550))
            showResult = true
        }
    }
}

private struct CameraFrameCorners: View {
    var body: some View {
        GeometryReader { proxy in
            let cornerLength = min(proxy.size.width, proxy.size.height) * 0.09
            Path { path in
                path.move(to: .init(x: 16, y: 16 + cornerLength)); path.addLine(to: .init(x: 16, y: 16)); path.addLine(to: .init(x: 16 + cornerLength, y: 16))
                path.move(to: .init(x: proxy.size.width - 16 - cornerLength, y: 16)); path.addLine(to: .init(x: proxy.size.width - 16, y: 16)); path.addLine(to: .init(x: proxy.size.width - 16, y: 16 + cornerLength))
                path.move(to: .init(x: 16, y: proxy.size.height - 16 - cornerLength)); path.addLine(to: .init(x: 16, y: proxy.size.height - 16)); path.addLine(to: .init(x: 16 + cornerLength, y: proxy.size.height - 16))
                path.move(to: .init(x: proxy.size.width - 16 - cornerLength, y: proxy.size.height - 16)); path.addLine(to: .init(x: proxy.size.width - 16, y: proxy.size.height - 16)); path.addLine(to: .init(x: proxy.size.width - 16, y: proxy.size.height - 16 - cornerLength))
            }
            .stroke(.white.opacity(0.9), lineWidth: 2)
        }
        .allowsHitTesting(false)
    }
}

private struct MissionMetric: View {
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.caption2.weight(.black)).foregroundStyle(.secondary)
            Text(value).font(.title3.bold().monospacedDigit())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
    }
}

private struct GoldButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .foregroundStyle(GerakTheme.ink)
            .background(GerakTheme.gold.opacity(configuration.isPressed ? 0.76 : 1))
            .clipShape(RoundedRectangle(cornerRadius: 9))
            .font(.headline.weight(.black))
    }
}

private struct MissionResultView: View {
    @Bindable var model: AppModel
    let mission: LandmarkMission
    let finish: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            PowerUpLandmarkView(progress: 1)
                .frame(height: 240)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            VStack(spacing: 6) {
                Text(model.missionComplete ? "Mission complete!" : "Mission ended")
                    .font(.largeTitle.bold())
                Text(model.missionComplete
                     ? "Your squats restored \(mission.name) and added \(model.currentReps * 10) tenaga to \(mission.state)."
                     : "You completed \(model.currentReps) verified squats. Your progress is still counted.")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
            }
            HStack {
                ResultMetric(value: "\(model.currentReps)", label: "valid reps")
                ResultMetric(value: "\(model.currentFormScore)%", label: "form")
                ResultMetric(value: "+25", label: "Wau tokens")
            }
            if model.missionComplete {
                Label("LencanaMY unlocked: \(RewardBadge.catalogue.first(where: { $0.id == mission.id })?.name ?? mission.name)", systemImage: "medal.fill")
                    .font(.headline)
                    .foregroundStyle(GerakTheme.forest)
            }
            Button("Return to Malaysia map", action: finish)
                .buttonStyle(GerakPrimaryButtonStyle())
        }
        .padding(20)
        .background(GerakTheme.paper)
        .foregroundStyle(GerakTheme.ink)
    }
}

private struct ResultMetric: View {
    let value: String
    let label: String
    var body: some View {
        VStack { Text(value).font(.title2.bold()); Text(label).font(.caption).foregroundStyle(.secondary) }
            .frame(maxWidth: .infinity)
    }
}
