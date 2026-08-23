import SwiftUI
import UIKit

struct SquatMissionView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var model: AppModel
    let mission: LandmarkMission

    @State private var camera = PoseCameraService()
    @State private var speechCoach = SpeechCoachService()
    @State private var demoMode = false
    @State private var secondsRemaining = 60
    @State private var showResult = false
    @State private var selectedExercise: ExerciseType = .squat
    @State private var coachLanguage: CoachLanguage = .malay
    @State private var enlargedExercise: ExerciseType?

    var body: some View {
        ZStack {
            GerakTheme.ink.ignoresSafeArea()

            VStack(spacing: 0) {
                missionHeader
                cameraStage
                lightControlPanel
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
        .onChange(of: model.coachCue) { _, cue in
            if isRejectedFormCue(cue) {
                speechCoach.speakRejectedRep(language: coachLanguage)
                UINotificationFeedbackGenerator().notificationOccurred(.error)
            }
        }
        .onDisappear {
            camera.stop()
            speechCoach.stop()
        }
        .sheet(item: $enlargedExercise) { exercise in
            ExerciseReferenceSheet(exercise: exercise)
        }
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

            HStack(spacing: 8) {
                Button {
                    camera.switchCamera()
                } label: {
                    Group {
                        if camera.isSwitchingCamera {
                            ProgressView().tint(.white)
                        } else {
                            Image(systemName: "camera.rotate.fill")
                        }
                    }
                    .frame(width: 40, height: 40)
                    .background(.white.opacity(0.10))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .disabled(demoMode || camera.isSwitchingCamera)
                .opacity(demoMode ? 0.45 : 1)
                .accessibilityLabel(camera.cameraPosition == .front ? "Switch to back camera" : "Switch to front camera")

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
                CameraPreview(session: camera.session, cameraPosition: camera.cameraPosition)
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
                            .foregroundStyle(.white)
                            .lineLimit(2)
                        Spacer()
                        Text("\(camera.trackedJointCount)/\(PoseJoint.allCases.count) joints")
                            .font(.caption2.monospacedDigit().weight(.bold))
                            .foregroundStyle(.white.opacity(0.82))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(.black.opacity(0.88))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .padding(12)

                    HStack {
                        Spacer()
                        CorrectFormReferenceCard(exercise: selectedExercise) {
                            enlargedExercise = selectedExercise
                        }
                    }
                    .padding(.trailing, 12)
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
        .aspectRatio(3.0 / 4.0, contentMode: .fit)
        .frame(maxWidth: .infinity)
        .clipped()
        .accessibilityLabel(demoMode ? "Animated Dataran Merdeka power-up" : "Live camera pose tracker")
    }

    private var lightControlPanel: some View {
        VStack(spacing: 0) {
            positionSelector
            Divider()
            feedbackPanel
            Divider()
            controlPanel
        }
        .background(GerakTheme.paper)
        .foregroundStyle(GerakTheme.ink)
        .environment(\.colorScheme, .light)
    }

    private var positionSelector: some View {
        HStack(spacing: 12) {
            ExerciseThumbnail(exercise: selectedExercise, size: 38)

            VStack(alignment: .leading, spacing: 2) {
                Text("EXERCISE")
                    .font(.caption2.weight(.black))
                    .foregroundStyle(GerakTheme.muted)
                Text(selectedExercise.instruction)
                    .font(.caption)
                    .lineLimit(1)
            }

            Spacer()

            Menu {
                ForEach(ExerciseType.allCases) { exercise in
                    Button {
                        selectedExercise = exercise
                    } label: {
                        Label {
                            Text(exercise.title)
                        } icon: {
                            if let image = ExerciseReferenceImageStore.image(for: exercise) {
                                Image(uiImage: image).renderingMode(.original)
                            } else {
                                Image(systemName: exercise.systemImage)
                            }
                        }
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    ExerciseThumbnail(exercise: selectedExercise, size: 24)
                    Text(selectedExercise.title).font(.subheadline.weight(.bold))
                    Image(systemName: "chevron.up.chevron.down").font(.caption2.weight(.black))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(.white)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(GerakTheme.muted.opacity(0.28)))
            }
            .disabled(model.currentReps > 0)
            .accessibilityHint(model.currentReps > 0 ? "Finish the current mission before changing exercise" : "Choose an exercise")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .onChange(of: selectedExercise) { _, newValue in
            model.selectExercise(newValue)
        }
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
            Menu {
                Picker("Coach language", selection: $coachLanguage) {
                    ForEach(CoachLanguage.allCases) { language in
                        Text(language.title).tag(language)
                    }
                }
            } label: {
                VStack(spacing: 2) {
                    Image(systemName: "speaker.wave.2.fill")
                    Text(coachLanguage.shortTitle)
                        .font(.caption2.weight(.black))
                }
                .foregroundStyle(GerakTheme.forest)
                .frame(width: 42, height: 42)
                .background(GerakTheme.forest.opacity(0.10))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .accessibilityLabel("Coach language: \(coachLanguage.title)")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
        .background(.white)
    }

    private var controlPanel: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                MissionMetric(
                    label: selectedExercise.metricLabel,
                    value: selectedExercise.isTimed
                        ? "\(model.currentReps)/\(model.currentTarget)s"
                        : "\(model.currentReps)/\(model.currentTarget)"
                )
                MissionMetric(label: "TENAGA", value: "+\(model.currentReps * 10)")
                MissionMetric(label: "FORM", value: model.currentFormScore == 0 ? "—" : "\(model.currentFormScore)%")
            }

            if demoMode {
                Button {
                    withAnimation { model.simulateRep() }
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                } label: {
                    VStack(spacing: 2) {
                        Text("Simulate \(selectedExercise.title.lowercased())")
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
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .foregroundStyle(GerakTheme.ink)
    }

    private func complete() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(550))
            showResult = true
        }
    }

    private func isRejectedFormCue(_ cue: String) -> Bool {
        [
            "Keep your knees tracking over your toes",
            "Keep your torso tall and centred",
            "Balance your weight evenly between both legs",
            "Go slightly lower for a valid rep",
            "Straighten both knees and keep your legs together",
            "Straighten your plank — keep hips in line with shoulders"
        ].contains(cue)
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
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 9))
        .overlay(RoundedRectangle(cornerRadius: 9).stroke(GerakTheme.muted.opacity(0.20)))
    }
}

private struct CorrectFormReferenceCard: View {
    let exercise: ExerciseType
    let onEnlarge: () -> Void

    var body: some View {
        Button(action: onEnlarge) {
            VStack(spacing: 0) {
                Group {
                    if let referenceImage {
                        Image(uiImage: referenceImage)
                            .resizable()
                            .scaledToFill()
                    } else {
                        ZStack {
                            Color.white
                            VStack(spacing: 5) {
                                Image(systemName: "figure.strengthtraining.traditional")
                                    .font(.title2)
                                Text(exercise.title)
                                    .font(.system(size: 8, weight: .black))
                            }
                            .foregroundStyle(GerakTheme.hibiscus)
                        }
                    }
                }
                .frame(width: 92, height: 104)
                .clipped()
                Text("TAP TO ENLARGE")
                    .font(.system(size: 8, weight: .black))
                    .tracking(0.3)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 5)
                    .background(.white)
                    .foregroundStyle(GerakTheme.ink)
            }
            .frame(width: 92)
            .clipShape(RoundedRectangle(cornerRadius: 9))
            .overlay(alignment: .topTrailing) {
                Image(systemName: "arrow.up.left.and.arrow.down.right")
                    .font(.system(size: 9, weight: .black))
                    .padding(5)
                    .foregroundStyle(.white)
                    .background(.black.opacity(0.72))
                    .clipShape(Circle())
                    .padding(4)
            }
        }
        .buttonStyle(.plain)
        .overlay(RoundedRectangle(cornerRadius: 9).stroke(.white, lineWidth: 2))
        .shadow(color: .black.opacity(0.28), radius: 5, y: 2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Correct form example for \(exercise.title)")
    }

    private var referenceImage: UIImage? {
        ExerciseReferenceImageStore.image(for: exercise)
    }
}

private struct ExerciseThumbnail: View {
    let exercise: ExerciseType
    let size: CGFloat

    var body: some View {
        Group {
            if let image = ExerciseReferenceImageStore.image(for: exercise) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: exercise.systemImage)
                    .foregroundStyle(GerakTheme.hibiscus)
            }
        }
        .frame(width: size, height: size)
        .background(GerakTheme.hibiscus.opacity(0.10))
        .clipShape(RoundedRectangle(cornerRadius: max(5, size * 0.22)))
    }
}

private struct ExerciseReferenceSheet: View {
    @Environment(\.dismiss) private var dismiss
    let exercise: ExerciseType

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                if let image = ExerciseReferenceImageStore.image(for: exercise) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                }
                VStack(spacing: 6) {
                    Text(exercise.title)
                        .font(.title.bold())
                    Text(exercise.instruction)
                        .font(.body)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(20)
            .background(GerakTheme.paper.ignoresSafeArea())
            .navigationTitle("Correct formation")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .environment(\.colorScheme, .light)
        .presentationDetents([.large])
    }
}

private enum ExerciseReferenceImageStore {
    private static let images: [String: UIImage] = ExerciseType.allCases.reduce(into: [:]) { images, exercise in
        if let path = Bundle.main.path(forResource: exercise.referenceImageName, ofType: "png"),
           let image = UIImage(contentsOfFile: path) {
            images[exercise.referenceImageName] = image
        } else if let image = UIImage(named: exercise.referenceImageName) {
            images[exercise.referenceImageName] = image
        }
    }

    static func image(for exercise: ExerciseType) -> UIImage? {
        images[exercise.referenceImageName]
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
                     ? "Your \(model.activeExercise.title.lowercased()) mission restored \(mission.name) and added \(model.currentReps * 10) tenaga to \(mission.state)."
                     : "You completed \(model.currentReps) verified \(model.activeExercise.isTimed ? "hold seconds" : "reps"). Your progress is still counted.")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
            }
            HStack {
                ResultMetric(value: "\(model.currentReps)", label: model.activeExercise.isTimed ? "hold seconds" : "valid reps")
                ResultMetric(value: "\(model.currentFormScore)%", label: "form")
                ResultMetric(value: "+25", label: "Power points")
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
