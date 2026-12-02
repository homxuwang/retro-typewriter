import Foundation
import Observation
import Photos
import SwiftUI
import UIKit

@MainActor
@Observable
final class TypewriterEditorViewModel {
    // Active Document State
    private(set) var currentDocument: Document
    var titleText: String
    var bodyText: String
    private(set) var savedDocuments: [Document] = []

    // Active Theme & Feel Configuration
    private(set) var activeTypewriter: TypewriterThemeManifest
    private(set) var activePaper: PaperThemeManifest
    private(set) var activeInk: InkThemeManifest
    private(set) var activeFont: FontSchemeManifest

    var keyboardMode: KeyboardMode
    var realisticModeEnabled: Bool
    var soundEnabled: Bool
    var soundVolume: Double
    var hapticsEnabled: Bool

    // Export State
    var exportedOutput: RenderedPNGOutput?
    var exportErrorMessage: String?
    var photoSaveFeedbackMessage: String?
    var isExporting: Bool = false

    // Shared Engines & Controllers
    let engine: TypewriterEngine
    let textController = TypewriterTextController()
    let configuration: DocumentEditingConfiguration

    private let repository: DocumentRepositoryProtocol
    private let settings: UserSettings
    private(set) var autoSaveCoordinator: AutoSaveCoordinator!

    init(
        repository: DocumentRepositoryProtocol,
        engine: TypewriterEngine,
        configuration: DocumentEditingConfiguration = .standard
    ) {
        self.repository = repository
        self.engine = engine
        self.configuration = configuration

        let loadedSettings: UserSettings
        do {
            loadedSettings = try repository.fetchOrCreateSettings()
        } catch {
            loadedSettings = UserSettings()
        }
        self.settings = loadedSettings

        let initialDoc: Document
        if let existing = try? repository.fetchMostRecentDocument() {
            initialDoc = existing
        } else if let created = try? repository.createDocument(
            type: configuration.documentType,
            paperID: loadedSettings.defaultPaperID,
            inkID: loadedSettings.defaultInkID,
            typewriterID: loadedSettings.selectedTypewriterID,
            fontID: loadedSettings.defaultFontID
        ) {
            initialDoc = created
        } else {
            initialDoc = Document(documentType: configuration.documentType)
        }

        self.currentDocument = initialDoc
        self.titleText = initialDoc.title
        self.bodyText = initialDoc.bodyText

        let catalog = engine.themeCatalog
        self.activeTypewriter = catalog.typewriter(id: initialDoc.typewriterID)
        self.activePaper = catalog.paper(id: initialDoc.paperID)
        self.activeInk = catalog.ink(id: initialDoc.inkID)
        self.activeFont = catalog.fontScheme(id: initialDoc.fontID)

        self.keyboardMode = loadedSettings.keyboardMode
        self.realisticModeEnabled = loadedSettings.realisticModeEnabled
        self.soundEnabled = loadedSettings.soundEnabled
        self.soundVolume = loadedSettings.soundVolume
        self.hapticsEnabled = loadedSettings.hapticsEnabled

        engine.applySettings(loadedSettings)

        self.autoSaveCoordinator = AutoSaveCoordinator(debounceMilliseconds: 800) { [weak self] in
            try self?.persistCurrentDocument()
        }
        reloadSavedDocuments()
    }

    var autoSaveState: AutoSaveState {
        autoSaveCoordinator.state
    }

    var availablePapers: [PaperThemeManifest] {
        engine.themeCatalog.papers
    }

    var availableInks: [InkThemeManifest] {
        engine.themeCatalog.inks
    }

    var wordOrCharacterCount: Int {
        bodyText.trimmingCharacters(in: .whitespacesAndNewlines).count
    }

    // MARK: - Editing & Events

    func onTitleChanged(_ newTitle: String) {
        titleText = newTitle
        currentDocument.title = newTitle
        currentDocument.updatedAt = Date()
        autoSaveCoordinator.scheduleSave()
    }

    func onBodyTextChanged(_ newBody: String) {
        bodyText = newBody
        currentDocument.bodyText = newBody
        currentDocument.updatedAt = Date()
        autoSaveCoordinator.scheduleSave()
    }

    func handleInputEvents(_ events: [TypewriterInputEvent], reduceMotion: Bool) {
        engine.handleInputEvents(events, reduceMotion: reduceMotion)
    }

    func triggerCarriageReturn() {
        textController.insertCarriageReturn()
    }

    func toggleKeyboardMode() {
        keyboardMode = (keyboardMode == .system) ? .retroMechanical : .system
        settings.keyboardMode = keyboardMode
        autoSaveCoordinator.saveImmediately()
    }

    func switchToSystemKeyboard() {
        guard keyboardMode != .system else { return }
        keyboardMode = .system
        settings.keyboardMode = .system
        autoSaveCoordinator.saveImmediately()
    }

    // MARK: - Theme & Settings Changes (Zero Text Loss)

    func selectPaper(_ paper: PaperThemeManifest) {
        activePaper = paper
        currentDocument.paperID = paper.id
        settings.defaultPaperID = paper.id
        currentDocument.updatedAt = Date()
        autoSaveCoordinator.saveImmediately()
    }

    func selectInk(_ ink: InkThemeManifest) {
        activeInk = ink
        currentDocument.inkID = ink.id
        settings.defaultInkID = ink.id
        currentDocument.updatedAt = Date()
        autoSaveCoordinator.saveImmediately()
    }

    func setSoundEnabled(_ enabled: Bool) {
        soundEnabled = enabled
        settings.soundEnabled = enabled
        engine.applySettings(settings)
        autoSaveCoordinator.saveImmediately()
    }

    func setSoundVolume(_ volume: Double) {
        soundVolume = volume
        settings.soundVolume = volume
        engine.applySettings(settings)
        autoSaveCoordinator.scheduleSave()
    }

    func setHapticsEnabled(_ enabled: Bool) {
        hapticsEnabled = enabled
        settings.hapticsEnabled = enabled
        engine.applySettings(settings)
        autoSaveCoordinator.saveImmediately()
    }

    func setRealisticModeEnabled(_ enabled: Bool) {
        realisticModeEnabled = enabled
        settings.realisticModeEnabled = enabled
        autoSaveCoordinator.saveImmediately()
    }

    // MARK: - Document Management & Lifecycle Save

    func createNewPage(reduceMotion: Bool) {
        autoSaveCoordinator.saveImmediately()
        do {
            let created = try repository.createDocument(
                type: configuration.documentType,
                paperID: settings.defaultPaperID,
                inkID: settings.defaultInkID,
                typewriterID: settings.selectedTypewriterID,
                fontID: settings.defaultFontID
            )
            loadDocument(created, playLoadAnimation: true, reduceMotion: reduceMotion)
            reloadSavedDocuments()
        } catch {
            exportErrorMessage = error.localizedDescription
        }
    }

    func openDocument(_ document: Document, reduceMotion: Bool) {
        autoSaveCoordinator.saveImmediately()
        loadDocument(document, playLoadAnimation: true, reduceMotion: reduceMotion)
    }

    func deleteDocument(_ document: Document, reduceMotion: Bool) {
        let deletingCurrent = document.id == currentDocument.id
        do {
            try repository.delete(document)
            reloadSavedDocuments()
            if deletingCurrent {
                if let fallback = savedDocuments.first {
                    loadDocument(fallback, playLoadAnimation: false, reduceMotion: reduceMotion)
                } else {
                    createNewPage(reduceMotion: reduceMotion)
                }
            }
        } catch {
            exportErrorMessage = error.localizedDescription
        }
    }

    func flushAutoSaveNow() {
        autoSaveCoordinator.saveImmediately()
        reloadSavedDocuments()
    }

    func reloadSavedDocuments() {
        savedDocuments = (try? repository.fetchAllDocuments()) ?? []
    }

    // MARK: - Offscreen PNG Export

    func preparePNGExport() {
        autoSaveCoordinator.saveImmediately()
        isExporting = true
        exportErrorMessage = nil
        photoSaveFeedbackMessage = nil

        let snapshot = ExportRenderSnapshot(
            title: titleText,
            bodyText: bodyText,
            documentDate: currentDocument.documentDate,
            renderSeed: currentDocument.unsignedRenderSeed,
            paper: activePaper,
            ink: activeInk,
            fontScheme: activeFont
        )

        Task.detached(priority: .userInitiated) {
            do {
                let output = try DocumentRenderEngine.renderOriginalRatioPNG(snapshot: snapshot)
                await MainActor.run {
                    self.exportedOutput = output
                    self.isExporting = false
                }
            } catch {
                await MainActor.run {
                    self.exportErrorMessage = error.localizedDescription
                    self.isExporting = false
                }
            }
        }
    }

    func saveExportedPNGToPhotos() {
        guard let pngData = exportedOutput?.pngData else { return }
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { [weak self] status in
            guard status == .authorized || status == .limited else {
                Task { @MainActor in
                    self?.photoSaveFeedbackMessage = String(localized: "export.saved.denied")
                }
                return
            }

            PHPhotoLibrary.shared().performChanges({
                let request = PHAssetCreationRequest.forAsset()
                request.addResource(with: .photo, data: pngData, options: nil)
            }) { success, error in
                Task { @MainActor in
                    if success {
                        self?.engine.hapticEngine.play(.completion)
                        self?.photoSaveFeedbackMessage = String(localized: "export.saved.success")
                    } else {
                        self?.photoSaveFeedbackMessage = error?.localizedDescription ?? String(localized: "editor.status.error")
                    }
                }
            }
        }
    }

    // MARK: - Private Helpers

    private func loadDocument(_ document: Document, playLoadAnimation: Bool, reduceMotion: Bool) {
        currentDocument = document
        titleText = document.title
        bodyText = document.bodyText

        let catalog = engine.themeCatalog
        activeTypewriter = catalog.typewriter(id: document.typewriterID)
        activePaper = catalog.paper(id: document.paperID)
        activeInk = catalog.ink(id: document.inkID)
        activeFont = catalog.fontScheme(id: document.fontID)

        if playLoadAnimation {
            engine.triggerPaperLoad(reduceMotion: reduceMotion)
        }
    }

    private func persistCurrentDocument() throws {
        currentDocument.title = titleText
        currentDocument.bodyText = bodyText
        currentDocument.paperID = activePaper.id
        currentDocument.inkID = activeInk.id
        currentDocument.typewriterID = activeTypewriter.id
        currentDocument.fontID = activeFont.id
        currentDocument.updatedAt = Date()
        try repository.save()
    }
}
