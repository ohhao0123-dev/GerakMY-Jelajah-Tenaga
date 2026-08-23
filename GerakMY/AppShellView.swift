import SwiftUI

struct AppShellView: View {
    @Bindable var model: AppModel

    var body: some View {
        TabView(selection: $model.selectedTab) {
            NavigationStack {
                MapMissionView(model: model)
            }
            .tabItem { Label("Explore", systemImage: "map.fill") }
            .tag(AppTab.map)

            NavigationStack {
                WeeklyProgressView(model: model)
            }
            .tabItem { Label("Progress", systemImage: "chart.bar.fill") }
            .tag(AppTab.progress)

            NavigationStack {
                CommunityView(model: model)
            }
            .tabItem { Label("Community", systemImage: "person.3.fill") }
            .tag(AppTab.community)

            NavigationStack {
                StateImpactView(model: model)
            }
            .tabItem { Label("Malaysia", systemImage: "building.columns.fill") }
            .tag(AppTab.impact)
        }
        .tint(GerakTheme.hibiscus)
    }
}
