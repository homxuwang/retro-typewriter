import Foundation
import Observation

enum AppTab: String, CaseIterable, Identifiable, Sendable {
    case home
    case journal
    case letters
    case studio

    var id: String { rawValue }

    var localizationKey: String {
        "tab.\(rawValue)"
    }

    var systemImage: String {
        switch self {
        case .home: return "deskclock"
        case .journal: return "book.closed"
        case .letters: return "envelope"
        case .studio: return "swatchpalette"
        }
    }
}

struct EditorSession: Identifiable {
    let id = UUID()
    let document: Document
}

/// Centralized navigation and modal editor presentation router.
@MainActor
@Observable
final class AppRouter {
    var selectedTab: AppTab = .home
    var activeEditorSession: EditorSession?
    var dataRevision: Int = 0

    func presentEditor(for document: Document) {
        activeEditorSession = EditorSession(document: document)
    }

    func dismissEditor() {
        activeEditorSession = nil
        notifyDataChanged()
    }

    func notifyDataChanged() {
        dataRevision &+= 1
    }
}
