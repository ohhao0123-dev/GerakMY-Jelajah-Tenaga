import SwiftUI

@main
struct GerakMYApp: App {
    @State private var appModel = AppModel()
    @AppStorage("gerakmy.hasCompletedTutorial") private var hasCompletedTutorial = false

    var body: some Scene {
        WindowGroup {
            Group {
                if hasCompletedTutorial {
                    AppShellView(model: appModel)
                } else {
                    OnboardingFlowView(model: appModel, isComplete: $hasCompletedTutorial)
                }
            }
        }
    }
}
