import SwiftData
import SwiftUI

@main
struct RetroTypewriterApp: App {
    @State private var environment = AppEnvironment()

    var body: some Scene {
        WindowGroup {
            TypewriterEditorView(viewModel: environment.makeEditorViewModel())
        }
        .modelContainer(environment.modelContainer)
    }
}
