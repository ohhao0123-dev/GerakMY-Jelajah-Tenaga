import MapKit
import SwiftUI

struct MapMissionView: View {
    @Bindable var model: AppModel
    @State private var selectedMission: LandmarkMission?
    @State private var pendingMission: LandmarkMission?
    @State private var cameraPosition: MapCameraPosition = .region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 4.2, longitude: 109.2),
            span: MKCoordinateSpan(latitudeDelta: 9.2, longitudeDelta: 21.5)
        )
    )

    var body: some View {
        ZStack(alignment: .bottom) {
            Map(position: $cameraPosition) {
                MapPolyline(coordinates: LandmarkMission.malaysiaTrail.map(\.coordinate))
                    .stroke(GerakTheme.gold.opacity(0.72), style: StrokeStyle(lineWidth: 3, dash: [7, 5]))

                ForEach(LandmarkMission.malaysiaTrail) { mission in
                    Annotation(mission.name, coordinate: mission.coordinate, anchor: .bottom) {
                        MissionMapNode(
                            mission: mission,
                            unlocked: model.isUnlocked(mission),
                            complete: model.completedMissionIDs.contains(mission.id)
                        )
                        .onTapGesture {
                            guard model.isUnlocked(mission) else { return }
                            withAnimation(.easeOut(duration: 0.2)) { selectedMission = mission }
                        }
                        .accessibilityAddTraits(.isButton)
                        .accessibilityLabel("\(mission.name), \(model.isUnlocked(mission) ? "unlocked" : "locked")")
                    }
                }
            }
            .mapStyle(.standard(elevation: .realistic, emphasis: .muted, pointsOfInterest: .excludingAll))
            .ignoresSafeArea(edges: .top)

            Button(action: startNextMission) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("MERDEKA TRAIL")
                            .font(.caption2.weight(.black))
                            .foregroundStyle(GerakTheme.hibiscus)
                        Text(nextMissionTitle)
                            .font(.headline.weight(.bold))
                            .foregroundStyle(GerakTheme.ink)
                        Label("Start camera mission", systemImage: "figure.strengthtraining.traditional")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(GerakTheme.forest)
                    }
                    Spacer()
                    EnergyBadge(energy: model.totalEnergy)
                }
                .gerakPanel()
                .padding(.horizontal, 14)
                .padding(.bottom, 10)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Start next available mission")
            .accessibilityHint("Opens the camera workout for the next unlocked landmark")
        }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(item: $selectedMission, onDismiss: launchPendingMission) { mission in
            MissionBriefView(model: model, mission: mission) {
                pendingMission = mission
            }
                .presentationDetents([.fraction(0.72), .large])
                .presentationDragIndicator(.visible)
        }
        .fullScreenCover(item: $model.currentMission) { mission in
            SquatMissionView(model: model, mission: mission)
        }
    }

    private var nextMission: LandmarkMission? {
        LandmarkMission.malaysiaTrail.first {
            model.isUnlocked($0) && !model.completedMissionIDs.contains($0.id)
        } ?? LandmarkMission.malaysiaTrail.first(where: model.isUnlocked)
    }

    private var nextMissionTitle: String {
        guard let mission = nextMission else { return "Keep building tenaga to unlock your next mission" }
        return "Start \(mission.name)"
    }

    private func startNextMission() {
        guard let mission = nextMission else { return }
        model.begin(mission)
    }

    private func launchPendingMission() {
        guard let mission = pendingMission else { return }
        pendingMission = nil
        model.begin(mission)
    }
}

private struct MissionMapNode: View {
    let mission: LandmarkMission
    let unlocked: Bool
    let complete: Bool

    var body: some View {
        VStack(spacing: 4) {
            ZStack(alignment: .topTrailing) {
                if let image = AssetImageStore.image(named: mission.imageName, extension: "jpg", folder: "Landmarks") {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 54, height: 54)
                        .clipShape(Circle())
                        .saturation(unlocked ? 1 : 0)
                        .opacity(unlocked ? 1 : 0.55)
                } else {
                    Circle().fill(unlocked ? GerakTheme.gold : GerakTheme.muted)
                        .frame(width: 54, height: 54)
                        .overlay(Image(systemName: mission.systemImage).foregroundStyle(GerakTheme.ink))
                }
                Image(systemName: complete ? "checkmark" : unlocked ? "bolt.fill" : "lock.fill")
                    .font(.system(size: 10, weight: .black))
                    .foregroundStyle(complete || !unlocked ? .white : GerakTheme.ink)
                    .frame(width: 22, height: 22)
                    .background(complete ? GerakTheme.forest : unlocked ? GerakTheme.gold : GerakTheme.muted)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(.white, lineWidth: 2))
                    .offset(x: 3, y: -3)
            }
            .overlay(Circle().stroke(.white, lineWidth: 3))
            .shadow(color: .black.opacity(0.24), radius: 3, y: 2)
            Text(mission.name)
                .font(.caption2.weight(.black))
                .foregroundStyle(GerakTheme.ink)
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(GerakTheme.paper)
                .clipShape(RoundedRectangle(cornerRadius: 5))
        }
    }
}

private struct EnergyBadge: View {
    let energy: Int

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: "bolt.fill")
                .foregroundStyle(GerakTheme.gold)
            Text("\(energy)")
                .font(.headline.monospacedDigit().weight(.black))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(GerakTheme.ink)
        .foregroundStyle(.white)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

private struct MissionBriefView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var model: AppModel
    let mission: LandmarkMission
    let requestStart: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if let image = AssetImageStore.image(named: mission.imageName, extension: "jpg", folder: "Landmarks") {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .frame(height: 220)
                        .clipped()
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                        .overlay(alignment: .bottomLeading) {
                            Text("PHOTO · \(mission.imageAttribution)")
                                .font(.system(size: 8, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(8)
                                .background(.black.opacity(0.58))
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                                .padding(9)
                        }
                }

                HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("\(mission.city.uppercased()) · \(mission.state.uppercased())")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(GerakTheme.hibiscus)
                    Text(mission.name)
                        .font(.title.bold())
                    if mission.localName != mission.name {
                        Text(mission.localName).font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                    }
                    Text(mission.description)
                        .font(.subheadline)
                        .padding(.top, 5)
                    Text("Power up this landmark with \(mission.targetReps) camera-verified movements.")
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: mission.systemImage)
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(GerakTheme.gold)
                }

                HStack {
                    MetricCell(label: "TARGET", value: "\(mission.targetReps) moves")
                    MetricCell(label: "BONUS", value: "+25 Power")
                    MetricCell(label: "TENAGA", value: "+\(mission.targetReps * 10)")
                }

                Button("Start camera mission") {
                    requestStart()
                    dismiss()
                }
                .buttonStyle(GerakPrimaryButtonStyle())
            }
            .padding(20)
        }
        .background(GerakTheme.paper)
        .foregroundStyle(GerakTheme.ink)
    }
}

private struct MetricCell: View {
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label).font(.caption2.weight(.black)).foregroundStyle(GerakTheme.muted)
            Text(value).font(.subheadline.weight(.bold))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
