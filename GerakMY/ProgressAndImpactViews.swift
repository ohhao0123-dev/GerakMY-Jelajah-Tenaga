import Charts
import SwiftUI

struct WeeklyProgressView: View {
    @Bindable var model: AppModel
    private let activity = [("Mon", 4), ("Tue", 8), ("Wed", 6), ("Thu", 10), ("Fri", 7), ("Sat", 0), ("Sun", 0)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("YOUR MOMENTUM").font(.caption.weight(.black)).tracking(1).foregroundStyle(GerakTheme.hibiscus)
                        Text("This week").font(.largeTitle.bold())
                    }
                    Spacer()
                    NavigationLink(destination: RewardRoomView(model: model)) {
                        VStack(spacing: 2) {
                            Image(systemName: "medal.fill").font(.title2)
                            Text("Rewards").font(.caption2.bold())
                        }
                        .foregroundStyle(GerakTheme.ink).padding(10).background(GerakTheme.gold).clipShape(RoundedRectangle(cornerRadius: 9))
                    }
                }

                HStack(spacing: 12) {
                    ProgressMetric(title: "ACTIVE MIN", value: "\(model.weeklyActiveMinutes)", note: "+2 vs last week")
                    ProgressMetric(title: "CHECK-INS", value: "\(model.checkInDates.count)", note: "this month")
                    ProgressMetric(title: "POWER", value: "\(model.powerPoints)", note: "redeem new fits")
                }

                CheckInCalendarView(checkIns: model.checkInDates)

                VStack(alignment: .leading, spacing: 10) {
                    Text("Active minutes by day").font(.headline)
                    Text("Current week · minutes of verified movement").font(.caption).foregroundStyle(.secondary)
                    Chart(Array(activity.enumerated()), id: \.offset) { _, point in
                        BarMark(x: .value("Day", point.0), y: .value("Minutes", point.1))
                            .foregroundStyle(GerakTheme.gold)
                            .cornerRadius(3)
                    }
                    .chartYAxis { AxisMarks(position: .leading) }
                    .frame(height: 170)
                }
                .gerakPanel()

                VStack(alignment: .leading, spacing: 10) {
                    Text("Restored landmarks").font(.title3.bold())
                    if model.completedMissionIDs.isEmpty {
                        Text("Complete your first mission to unlock its LencanaMY badge.").foregroundStyle(.secondary).padding(.vertical, 12)
                    } else {
                        ForEach(LandmarkMission.malaysiaTrail.filter { model.completedMissionIDs.contains($0.id) }) { mission in
                            HStack {
                                Image(systemName: mission.systemImage).foregroundStyle(GerakTheme.gold)
                                VStack(alignment: .leading) { Text(mission.name).font(.headline); Text("Badge earned · +25 Power").font(.caption).foregroundStyle(.secondary) }
                                Spacer(); Image(systemName: "checkmark.seal.fill").foregroundStyle(GerakTheme.forest)
                            }.padding(.vertical, 7)
                        }
                    }
                }.gerakPanel()
            }.padding(16)
        }
        .background(GerakTheme.ink)
        .foregroundStyle(.white)
        .navigationTitle("Progress")
        .toolbarBackground(GerakTheme.ink, for: .navigationBar)
    }
}

private struct ProgressMetric: View {
    let title: String
    let value: String
    let note: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption2.weight(.black)).foregroundStyle(GerakTheme.hibiscus)
            Text(value).font(.title.bold().monospacedDigit())
            Text(note).font(.caption2).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity, alignment: .leading).gerakPanel()
    }
}

private struct CheckInCalendarView: View {
    let checkIns: [Date]
    private let calendar = Calendar.current

    private var monthTitle: String { Date.now.formatted(.dateTime.month(.wide).year()) }
    private var days: [Date?] {
        guard let interval = calendar.dateInterval(of: .month, for: .now),
              let range = calendar.range(of: .day, in: .month, for: .now) else { return [] }
        let weekday = calendar.component(.weekday, from: interval.start)
        let leading = Array<Date?>(repeating: nil, count: weekday - 1)
        return leading + range.compactMap { calendar.date(byAdding: .day, value: $0 - 1, to: interval.start) }.map(Optional.some)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack { Text("Check-in calendar").font(.headline); Spacer(); Text(monthTitle).font(.subheadline.bold()).foregroundStyle(GerakTheme.forest) }
            HStack {
                ForEach(Array(calendar.veryShortWeekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                    Text(symbol)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 9) {
                ForEach(Array(days.enumerated()), id: \.offset) { _, date in
                    if let date {
                        let checked = checkIns.contains { calendar.isDate($0, inSameDayAs: date) }
                        Text("\(calendar.component(.day, from: date))")
                            .font(.caption.monospacedDigit().weight(checked ? .black : .medium))
                            .foregroundStyle(checked ? .white : GerakTheme.ink)
                            .frame(width: 31, height: 31)
                            .background(checked ? GerakTheme.hibiscus : Color.clear)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(GerakTheme.muted.opacity(0.25)))
                    } else { Color.clear.frame(height: 31) }
                }
            }
            Text("\(checkIns.count) movement days recorded · red circles are completed check-ins").font(.caption).foregroundStyle(.secondary)
        }.gerakPanel()
    }
}

struct StateImpactView: View {
    @Bindable var model: AppModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                impactHeader
                normalizedChart
                populationChart
                sourceCard
            }.padding(16)
        }
        .background(Color(red: 0.97, green: 0.96, blue: 0.93))
        .foregroundStyle(GerakTheme.ink)
        .environment(\.colorScheme, .light)
        .navigationTitle("Malaysia Impact")
        .toolbarBackground(.white, for: .navigationBar)
        .toolbarColorScheme(.light, for: .navigationBar)
    }

    private var impactHeader: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("MALAYSIA IMPACT").font(.caption.weight(.black)).tracking(1).foregroundStyle(GerakTheme.hibiscus)
            Text("A fair challenge for every state").font(.largeTitle.bold())
            Text("Rankings use verified completions per 10,000 residents, so a smaller state is not disadvantaged by population size.").foregroundStyle(.secondary)
            HStack {
                ImpactKPI(value: "16", label: "states & territories")
                ImpactKPI(value: "2026", label: "population vintage")
                ImpactKPI(value: "10k", label: "score denominator")
            }
        }
        .padding(18).background(.white).clipShape(RoundedRectangle(cornerRadius: 14)).shadow(color: .black.opacity(0.05), radius: 8, y: 3)
    }

    private var normalizedChart: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Demo participation rate by state").font(.title3.bold())
            Text("Verified completion fixtures per 10,000 residents · official population denominator").font(.caption).foregroundStyle(.secondary)
            Chart(Array(PopulationService.scores.prefix(8))) { entry in
                BarMark(x: .value("Completions per 10,000", entry.scorePerTenThousand), y: .value("State", entry.state))
                    .foregroundStyle(entry.state == model.selectedState ? GerakTheme.hibiscus : GerakTheme.gold)
                    .annotation(position: .trailing) { Text(entry.scorePerTenThousand, format: .number.precision(.fractionLength(1))).font(.caption2.monospacedDigit()).foregroundStyle(GerakTheme.ink) }
            }
            .chartXAxis { AxisMarks(position: .bottom) }
            .frame(height: 300)
            Text("Completion totals are demo fixtures; the normalization formula is production-ready.").font(.caption2).foregroundStyle(.secondary)
        }
        .padding(16).background(.white).clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var populationChart: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Population by state").font(.title3.bold())
            Text("Millions of residents · 2026 estimate · both sexes, all ages and ethnicities").font(.caption).foregroundStyle(.secondary)
            Chart(PopulationService.populations.sorted { $0.populationThousands > $1.populationThousands }) { entry in
                BarMark(x: .value("Population (millions)", entry.populationMillions), y: .value("State", entry.state))
                    .foregroundStyle(GerakTheme.forest)
            }
            .chartXAxis { AxisMarks(position: .bottom) }
            .frame(height: 470)
        }
        .padding(16).background(.white).clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var sourceCard: some View {
        VStack(alignment: .leading, spacing: 9) {
            Label("Official source", systemImage: "checkmark.seal.fill").font(.headline).foregroundStyle(GerakTheme.forest)
            Link(destination: PopulationService.sourceURL) { Label("Population Table: States — data.gov.my", systemImage: "arrow.up.right.square") }
            Text(PopulationService.sourceNote).font(.caption).foregroundStyle(.secondary)
            Divider()
            Label("Raw camera video stays on-device", systemImage: "lock.shield.fill")
            Label("Only verified rep events contribute", systemImage: "figure.strengthtraining.traditional")
        }
        .padding(16).background(.white).clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

private struct ImpactKPI: View {
    let value: String
    let label: String
    var body: some View { VStack(alignment: .leading, spacing: 2) { Text(value).font(.title2.bold().monospacedDigit()); Text(label).font(.caption2).foregroundStyle(.secondary) }.frame(maxWidth: .infinity, alignment: .leading) }
}
