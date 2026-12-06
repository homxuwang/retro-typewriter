import SwiftData
import SwiftUI

@main
struct RetroTypewriterApp: App {
    @State private var environment: AppEnvironment

    init() {
        let isUITesting = ProcessInfo.processInfo.arguments.contains("--uitesting")
        _environment = State(initialValue: AppEnvironment(inMemory: isUITesting))
    }

    var body: some Scene {
        WindowGroup {
            MainShellView(environment: environment)
        }
        .modelContainer(environment.modelContainer)
    }
}
