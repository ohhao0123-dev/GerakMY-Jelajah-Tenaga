import SwiftUI

struct OnboardingFlowView: View {
    @Bindable var model: AppModel
    @Binding var isComplete: Bool
    @State private var page = 0
    @State private var trialReps = 0

    private let pages = [
        TutorialPage(
            eyebrow: "SELAMAT DATANG",
            title: "Move yourself. Power Malaysia.",
            detail: "GerakMY turns camera-verified movement into tenaga for Malaysian landmarks.",
            symbol: "figure.strengthtraining.traditional",
            accent: GerakTheme.hibiscus
        ),
        TutorialPage(
            eyebrow: "EXPLORE",
            title: "Choose a landmark mission",
            detail: "Tap an unlocked pin, review the target, then start. More landmarks open as your tenaga grows.",
            symbol: "map.fill",
            accent: GerakTheme.gold
        ),
        TutorialPage(
            eyebrow: "MOVE SAFELY",
            title: "Let Vision check your squat",
            detail: "Keep hips, knees and ankles visible. Raw camera video stays on your iPhone.",
            symbol: "viewfinder",
            accent: GerakTheme.forest
        )
    ]

    var body: some View {
        ZStack {
            GerakTheme.ink.ignoresSafeArea()
            if page < pages.count {
                tutorialPage(pages[page])
            } else {
                trialPage
            }
        }
        .foregroundStyle(.white)
    }

    private func tutorialPage(_ content: TutorialPage) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("GERAKMY").font(.headline.weight(.black))
                Spacer()
                Text("\(page + 1) / 4").font(.caption.monospacedDigit().weight(.bold)).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: content.symbol)
                .font(.system(size: 82, weight: .black))
                .foregroundStyle(content.accent)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, 34)
            Text(content.eyebrow).font(.caption.weight(.black)).tracking(1.2).foregroundStyle(content.accent)
            Text(content.title).font(.system(size: 43, weight: .black, design: .rounded)).padding(.vertical, 10)
            Text(content.detail).font(.title3).foregroundStyle(.secondary).lineSpacing(4)
            Spacer()
            pageDots
            Button("Continue") { withAnimation(.easeInOut) { page += 1 } }
                .buttonStyle(GerakPrimaryButtonStyle())
        }
        .padding(24)
    }

    private var trialPage: some View {
        VStack(spacing: 20) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("TRIAL ROUND").font(.caption.weight(.black)).tracking(1.1).foregroundStyle(GerakTheme.gold)
                    Text("Three practice squats").font(.largeTitle.bold())
                }
                Spacer()
                Text("4 / 4").font(.caption.monospacedDigit().weight(.bold)).foregroundStyle(.secondary)
            }
            PowerUpLandmarkView(progress: Double(trialReps) / 3)
                .frame(maxHeight: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(alignment: .topTrailing) {
                    Text("\(trialReps)/3")
                        .font(.title.bold().monospacedDigit())
                        .padding(12)
                        .background(.black.opacity(0.62))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .padding(12)
                }
            VStack(alignment: .leading, spacing: 7) {
                Label(trialReps == 0 ? "Stand tall, then lower with control" : trialReps < 3 ? "Valid practice rep" : "Trial complete — you are ready", systemImage: trialReps < 3 ? "figure.strengthtraining.traditional" : "checkmark.seal.fill")
                    .font(.headline)
                Text("Simulator-friendly practice. Your live mission will use the camera on a physical iPhone.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if trialReps < 3 {
                Button("Simulate practice squat") { withAnimation { trialReps += 1 } }
                    .buttonStyle(GoldTrialButtonStyle())
            } else {
                Button("Enter Merdeka Trail") { isComplete = true }
                    .buttonStyle(GerakPrimaryButtonStyle())
            }
        }
        .padding(24)
    }

    private var pageDots: some View {
        HStack(spacing: 7) {
            ForEach(0..<4, id: \.self) { index in
                Capsule().fill(index == page ? GerakTheme.hibiscus : .white.opacity(0.18))
                    .frame(width: index == page ? 28 : 8, height: 8)
            }
        }
        .padding(.bottom, 18)
    }
}

private struct TutorialPage {
    let eyebrow: String
    let title: String
    let detail: String
    let symbol: String
    let accent: Color
}

private struct GoldTrialButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.black))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .foregroundStyle(GerakTheme.ink)
            .background(GerakTheme.gold.opacity(configuration.isPressed ? 0.76 : 1))
            .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}
