import SwiftData
import SwiftUI

@main
struct RetroTypewriterApp: App {
    @State private var environment = AppEnvironment()

    var body: some Scene {
        WindowGroup {
            MainShellView(environment: environment)
        }
        .modelContainer(environment.modelContainer)
    }
}
