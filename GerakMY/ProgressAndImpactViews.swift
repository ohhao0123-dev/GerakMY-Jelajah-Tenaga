import Charts
import SwiftUI

struct WeeklyProgressView: View {
    @Bindable var model: AppModel

    private let activity = [
        ("M", 4), ("T", 8), ("W", 6), ("T", 10), ("F", 7), ("S", 0), ("S", 0)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Text("This week")
                    .font(.largeTitle.bold())

                VStack(alignment: .leading, spacing: 5) {
                    Text("ACTIVE MINUTES").font(.caption.weight(.black)).foregroundStyle(GerakTheme.hibiscus)
                    Text("\(model.weeklyActiveMinutes)")
                        .font(.system(size: 64, weight: .black, design: .rounded))
                    Text("2 minutes more than last week")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(GerakTheme.forest)
                }
                .gerakPanel()

                Chart(Array(activity.enumerated()), id: \.offset) { _, point in
                    BarMark(
                        x: .value("Day", point.0),
                        y: .value("Minutes", point.1)
                    )
                    .foregroundStyle(point.0 == "F" ? GerakTheme.hibiscus : GerakTheme.gold)
                    .cornerRadius(3)
                }
                .chartYAxis(.hidden)
                .frame(height: 190)
                .gerakPanel()

                VStack(alignment: .leading, spacing: 0) {
                    Text("Restored landmarks")
                        .font(.title3.bold())
                        .padding(.bottom, 8)
                    if model.completedMissionIDs.isEmpty {
                        Text("Complete your first squat mission to light up the national trail.")
                            .foregroundStyle(.secondary)
                            .padding(.vertical, 16)
                    } else {
                        ForEach(LandmarkMission.malaysiaTrail.filter { model.completedMissionIDs.contains($0.id) }) { mission in
                            HStack {
                                Image(systemName: mission.systemImage).foregroundStyle(GerakTheme.gold)
                                VStack(alignment: .leading) {
                                    Text(mission.name).font(.headline)
                                    Text(mission.state).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "checkmark.circle.fill").foregroundStyle(GerakTheme.forest)
                            }
                            .padding(.vertical, 10)
                            Divider()
                        }
                    }
                }
                .gerakPanel()
            }
            .padding(16)
        }
        .background(GerakTheme.ink)
        .foregroundStyle(.white)
        .navigationTitle("Progress")
        .toolbarBackground(GerakTheme.ink, for: .navigationBar)
    }
}

struct StateImpactView: View {
    @Bindable var model: AppModel

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 7) {
                    Text("Fair state challenge")
                        .font(.title2.bold())
                    Text("Communities rank by verified mission completions per 10,000 residents—not raw totals—so smaller states can compete fairly.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text("score = completions ÷ population × 10,000")
                        .font(.caption.monospaced().weight(.bold))
                        .foregroundStyle(GerakTheme.forest)
                }
                .padding(.vertical, 8)
            }

            Section("NATIONAL STANDINGS") {
                ForEach(Array(PopulationService.scores.enumerated()), id: \.element.id) { index, entry in
                    HStack(spacing: 12) {
                        Text("\(index + 1)")
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .frame(width: 24)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.state).font(.headline)
                            Text("\(entry.verifiedCompletions.formatted()) demo completions")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 1) {
                            Text(entry.scorePerTenThousand, format: .number.precision(.fractionLength(1)))
                                .font(.headline.monospacedDigit())
                            Text("per 10k").font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                    .listRowBackground(entry.state == model.selectedState ? GerakTheme.gold.opacity(0.22) : Color.clear)
                }
            }

            Section("SOURCE") {
                Link(destination: PopulationService.sourceURL) {
                    Label("Population Table: States — data.gov.my", systemImage: "arrow.up.right.square")
                }
                Text(PopulationService.sourceNote)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("DATA BOUNDARY") {
                Label("Raw camera video stays on-device", systemImage: "lock.shield.fill")
                Label("Only verified rep events contribute to scores", systemImage: "checkmark.seal.fill")
                Label("Completion totals shown here are demo fixtures", systemImage: "info.circle.fill")
            }
        }
        .scrollContentBackground(.hidden)
        .background(GerakTheme.paper)
        .foregroundStyle(GerakTheme.ink)
        .navigationTitle("Malaysia impact")
    }
}
