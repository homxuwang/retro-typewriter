import Foundation
import Observation

enum AutoSaveState: Equatable, Sendable {
    case idle
    case saving
    case saved(Date)
    case failed(String)
}

/// Coordinates debounced auto-save during active typing and immediate synchronous save
/// on backgrounding, theme change, or editor exit so no content is lost.
@MainActor
@Observable
final class AutoSaveCoordinator {
    private(set) var state: AutoSaveState = .idle
    private var pendingTask: Task<Void, Never>?
    private let debounceNanoseconds: UInt64
    private let saveHandler: @MainActor () throws -> Void

    init(
        debounceMilliseconds: UInt64 = 800,
        saveHandler: @escaping @MainActor () throws -> Void
    ) {
        self.debounceNanoseconds = debounceMilliseconds * 1_000_000
        self.saveHandler = saveHandler
    }

    func scheduleSave() {
        pendingTask?.cancel()
        state = .saving
        let delay = debounceNanoseconds
        pendingTask = Task { [weak self] in
            do {
                try await Task.sleep(nanoseconds: delay)
            } catch {
                return
            }
            guard !Task.isCancelled else { return }
            self?.performSave()
        }
    }

    func saveImmediately() {
        pendingTask?.cancel()
        pendingTask = nil
        performSave()
    }

    private func performSave() {
        do {
            try saveHandler()
            state = .saved(Date())
        } catch {
            state = .failed(error.localizedDescription)
        }
    }
}
