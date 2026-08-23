import SwiftUI

@main
struct GerakMYApp: App {
    @State private var appModel = AppModel()

    var body: some Scene {
        WindowGroup {
            AppShellView(model: appModel)
                .preferredColorScheme(.dark)
        }
    }
}
