import SwiftUI

struct AppShellView: View {
    @Bindable var model: AppModel

    var body: some View {
        TabView(selection: $model.selectedTab) {
            NavigationStack {
                MapMissionView(model: model)
            }
            .tag(AppTab.map)

            NavigationStack {
                CommunityView(model: model)
            }
            .tag(AppTab.community)

            NavigationStack {
                WeeklyProgressView(model: model)
            }
            .tag(AppTab.progress)

            NavigationStack {
                StateImpactView(model: model)
            }
            .tag(AppTab.impact)
        }
        .toolbar(.hidden, for: .tabBar)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            GerakBottomDrawer(selection: $model.selectedTab)
        }
        .tint(GerakTheme.hibiscus)
    }
}

private struct GerakBottomDrawer: View {
    @Binding var selection: AppTab

    private let items: [(tab: AppTab, title: String, icon: String)] = [
        (.map, "Home", "house.fill"),
        (.community, "Workouts", "dumbbell.fill"),
        (.progress, "Progress", "chart.bar.fill"),
        (.impact, "Profile", "person.fill")
    ]

    var body: some View {
        HStack(spacing: 4) {
            ForEach(items, id: \.tab) { item in
                Button {
                    withAnimation(.easeOut(duration: 0.18)) {
                        selection = item.tab
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: item.icon)
                            .font(.system(size: 17, weight: .bold))
                        Text(item.title)
                            .font(.system(size: 10, weight: .bold))
                    }
                    .foregroundStyle(selection == item.tab ? GerakTheme.hibiscus : GerakTheme.muted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(selection == item.tab ? GerakTheme.hibiscus.opacity(0.10) : .clear)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(item.title)
                .accessibilityAddTraits(selection == item.tab ? .isSelected : [])
            }
        }
        .padding(6)
        .background(.ultraThinMaterial)
        .background(GerakTheme.cream.opacity(0.90))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(.white.opacity(0.85)))
        .shadow(color: .black.opacity(0.16), radius: 12, y: 4)
        .padding(.horizontal, 14)
        .padding(.top, 7)
        .padding(.bottom, 5)
    }
}
