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
    var documentDate: Date
    var isFavorite: Bool
    private(set) var savedDocuments: [Document] = []

    // Journal Metadata State
    var mood: MoodType?
    var weather: WeatherType?
    var tags: [String]
    var promptID: String?
    private(set) var attachments: [DocumentAttachment]
    private(set) var decorations: [DecorationPlacement] = []

    // Letter Metadata State
    var letterRecipient: String = ""
    var letterSender: String = ""
    var letterSignature: String = ""
    var letterTemplateID: String = "tpl_blank"

    // Postcard Metadata State
    var editingPostcardFront: Bool = true
    var postcardLayoutID: String = "pc_classic"
    var postcardLocation: String = ""
    var postcardRecipient: String = ""
    var postcardAddress: String = ""
    var postcardFilterID: String = "warm_film"
    var postcardStampID: String = "stamp_botanical_fern"
    var postcardPostmarkID: String = "postmark_circle_waves"
    private(set) var postcardFrontImage: UIImage?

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

    // Export State (kept compatible with Phase 1 tests & sheets)
    var exportedOutput: RenderedPNGOutput?
    var exportedPDFOutput: RenderedPDFOutput?
    var exportErrorMessage: String?
    var photoSaveFeedbackMessage: String?
    var isExporting: Bool = false

    // Shared Engines & Controllers
    let engine: TypewriterEngine
    let textController = TypewriterTextController()
    let configuration: DocumentEditingConfiguration
    let fileStorage: FileStorageService

    private let repository: DocumentRepositoryProtocol
    private let settings: UserSettings
    private(set) var autoSaveCoordinator: AutoSaveCoordinator!

    init(
        repository: DocumentRepositoryProtocol,
        engine: TypewriterEngine,
        fileStorage: FileStorageService = .shared,
        document: Document? = nil,
        configuration: DocumentEditingConfiguration = .standard
    ) {
        self.repository = repository
        self.engine = engine
        self.fileStorage = fileStorage
        self.configuration = configuration

        let loadedSettings: UserSettings
        do {
            loadedSettings = try repository.fetchOrCreateSettings()
        } catch {
            loadedSettings = UserSettings()
        }
        self.settings = loadedSettings

        let initialDoc: Document
        if let provided = document {
            initialDoc = provided
        } else if let existing = try? repository.fetchMostRecentDocument() {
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

        if initialDoc.documentType == .journal && initialDoc.journalMetadata == nil {
            initialDoc.journalMetadata = JournalMetadata(documentID: initialDoc.id, document: initialDoc)
        } else if initialDoc.documentType == .letter && initialDoc.letterMetadata == nil {
            initialDoc.letterMetadata = LetterMetadata(documentID: initialDoc.id, document: initialDoc)
        } else if initialDoc.documentType == .postcard && initialDoc.postcardMetadata == nil {
            initialDoc.postcardMetadata = PostcardMetadata(documentID: initialDoc.id, document: initialDoc)
        }

        self.currentDocument = initialDoc
        self.titleText = initialDoc.title
        self.bodyText = initialDoc.bodyText
        self.documentDate = initialDoc.documentDate
        self.isFavorite = initialDoc.isFavorite
        self.mood = initialDoc.journalMetadata?.mood
        self.weather = initialDoc.journalMetadata?.weather
        self.tags = initialDoc.journalMetadata?.tags ?? []
        self.promptID = initialDoc.journalMetadata?.promptID
        self.attachments = (initialDoc.attachments ?? []).sorted(by: { $0.sortOrder < $1.sortOrder })
        self.decorations = (initialDoc.decorations ?? []).sorted(by: { $0.zIndex < $1.zIndex })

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
        engine.applyTypewriterTheme(activeTypewriter)
        syncCorrespondenceFields(from: initialDoc)

        self.autoSaveCoordinator = AutoSaveCoordinator(debounceMilliseconds: 800) { [weak self] in
            try self?.persistCurrentDocument()
        }
        reloadSavedDocuments()
    }

    var autoSaveState: AutoSaveState { autoSaveCoordinator.state }
    var availableTypewriters: [TypewriterThemeManifest] { engine.themeCatalog.typewriters }
    var availablePapers: [PaperThemeManifest] { engine.themeCatalog.papers }
    var availableInks: [InkThemeManifest] { engine.themeCatalog.inks }
    var availableFonts: [FontSchemeManifest] { engine.themeCatalog.fonts }
    var isJournalDocument: Bool { currentDocument.documentType == .journal }
    var isLetterDocument: Bool { currentDocument.documentType == .letter }
    var isPostcardDocument: Bool { currentDocument.documentType == .postcard }

    var activeStickerPageIndex: Int {
        if isPostcardDocument {
            return editingPostcardFront ? 0 : 1
        }
        return 0
    }

    var decorationSnapshots: [DecorationPlacementSnapshot] {
        decorations.map { DecorationPlacementSnapshot(placement: $0) }
    }

    var activePrompt: WritingPrompt? {
        guard let promptID else { return nil }
        return WritingPromptLibrary.prompt(byID: promptID)
    }

    var wordOrCharacterCount: Int {
        bodyText.trimmingCharacters(in: .whitespacesAndNewlines).count
    }

    // MARK: - Core Editing & Events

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

    // MARK: - Journal Metadata & Photos

    func setDocumentDate(_ date: Date) {
        documentDate = date
        currentDocument.documentDate = date
        currentDocument.updatedAt = Date()
        autoSaveCoordinator.saveImmediately()
    }

    func toggleFavorite() {
        isFavorite.toggle()
        currentDocument.isFavorite = isFavorite
        currentDocument.updatedAt = Date()
        engine.hapticEngine.play(.keyStrike)
        autoSaveCoordinator.saveImmediately()
    }

    func setMood(_ newMood: MoodType?) {
        mood = newMood
        ensureJournalMetadata().mood = newMood
        currentDocument.updatedAt = Date()
        autoSaveCoordinator.saveImmediately()
    }

    func setWeather(_ newWeather: WeatherType?) {
        weather = newWeather
        ensureJournalMetadata().weather = newWeather
        currentDocument.updatedAt = Date()
        autoSaveCoordinator.saveImmediately()
    }

    func addTag(_ rawTag: String) {
        let normalized = rawTag
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "#", with: "")
        guard !normalized.isEmpty else { return }
        if !tags.contains(where: { $0.caseInsensitiveCompare(normalized) == .orderedSame }) {
            tags.append(normalized)
            ensureJournalMetadata().tags = tags
            currentDocument.updatedAt = Date()
            autoSaveCoordinator.saveImmediately()
        }
    }

    func removeTag(_ tag: String) {
        tags.removeAll(where: { $0 == tag })
        ensureJournalMetadata().tags = tags
        currentDocument.updatedAt = Date()
        autoSaveCoordinator.saveImmediately()
    }

    func addPhoto(imageData: Data) {
        do {
            let added = try repository.addPhotoAttachment(imageData: imageData, to: currentDocument)
            attachments.append(added)
            engine.hapticEngine.play(.completion)
        } catch {
            exportErrorMessage = error.localizedDescription
        }
    }

    func removePhoto(_ attachment: DocumentAttachment) {
        do {
            try repository.removeAttachment(attachment, from: currentDocument)
            attachments.removeAll(where: { $0.id == attachment.id })
        } catch {
            exportErrorMessage = error.localizedDescription
        }
    }

    func thumbnailImage(for attachment: DocumentAttachment) -> UIImage? {
        fileStorage.loadThumbnail(relativePath: attachment.localFilePath)
    }

    // MARK: - Letter Metadata (Zero Body Loss on Theme/Template Changes)

    func setLetterRecipient(_ value: String) {
        letterRecipient = value
        ensureLetterMetadata().recipient = value
        currentDocument.updatedAt = Date()
        autoSaveCoordinator.scheduleSave()
    }

    func setLetterSender(_ value: String) {
        letterSender = value
        ensureLetterMetadata().sender = value
        currentDocument.updatedAt = Date()
        autoSaveCoordinator.scheduleSave()
    }

    func setLetterSignature(_ value: String) {
        letterSignature = value
        ensureLetterMetadata().signature = value
        currentDocument.updatedAt = Date()
        autoSaveCoordinator.scheduleSave()
    }

    func applyLetterTemplate(_ template: LetterTemplateManifest) {
        // Content & layout are strictly separated: bodyText, recipient, sender, signature are never cleared.
        letterTemplateID = template.id
        let meta = ensureLetterMetadata()
        meta.templateID = template.id
        meta.envelopeID = template.defaultEnvelopeID
        meta.waxSealID = template.defaultWaxSealID
        meta.stampID = template.defaultStampID

        let catalog = engine.themeCatalog
        activePaper = catalog.paper(id: template.defaultPaperID)
        activeInk = catalog.ink(id: template.defaultInkID)
        currentDocument.paperID = activePaper.id
        currentDocument.inkID = activeInk.id
        currentDocument.updatedAt = Date()
        autoSaveCoordinator.saveImmediately()
    }

    // MARK: - Postcard Front & Back Metadata

    func setPostcardLayout(_ template: PostcardTemplateManifest) {
        postcardLayoutID = template.id
        ensurePostcardMetadata().layoutID = template.id
        currentDocument.updatedAt = Date()
        autoSaveCoordinator.saveImmediately()
    }

    func setPostcardFilter(_ filterID: String) {
        postcardFilterID = filterID
        ensurePostcardMetadata().filterID = filterID
        currentDocument.updatedAt = Date()
        autoSaveCoordinator.saveImmediately()
    }

    func setPostcardLocation(_ value: String) {
        postcardLocation = value
        ensurePostcardMetadata().locationText = value
        currentDocument.updatedAt = Date()
        autoSaveCoordinator.scheduleSave()
    }

    func setPostcardRecipient(_ value: String) {
        postcardRecipient = value
        ensurePostcardMetadata().recipient = value
        currentDocument.updatedAt = Date()
        autoSaveCoordinator.scheduleSave()
    }

    func setPostcardAddress(_ value: String) {
        postcardAddress = value
        ensurePostcardMetadata().addressText = value
        currentDocument.updatedAt = Date()
        autoSaveCoordinator.scheduleSave()
    }

    func setPostcardStamp(_ stampID: String) {
        postcardStampID = stampID
        ensurePostcardMetadata().stampID = stampID
        currentDocument.updatedAt = Date()
        autoSaveCoordinator.saveImmediately()
    }

    func setPostcardPostmark(_ postmarkID: String) {
        postcardPostmarkID = postmarkID
        ensurePostcardMetadata().postmarkID = postmarkID
        currentDocument.updatedAt = Date()
        autoSaveCoordinator.saveImmediately()
    }

    func setPostcardFrontPhoto(imageData: Data) {
        do {
            // Replace previous front photo attachment cleanly to prevent orphaned clutter.
            let oldFrontID = ensurePostcardMetadata().frontImageID
            let added = try repository.addPhotoAttachment(imageData: imageData, to: currentDocument)
            ensurePostcardMetadata().frontImageID = added.id
            attachments.append(added)

            if let oldFrontID, let oldAttachment = attachments.first(where: { $0.id == oldFrontID }) {
                try? repository.removeAttachment(oldAttachment, from: currentDocument)
                attachments.removeAll(where: { $0.id == oldFrontID })
            }

            postcardFrontImage = fileStorage.loadImage(relativePath: added.localFilePath)
            engine.hapticEngine.play(.completion)
            autoSaveCoordinator.saveImmediately()
        } catch {
            exportErrorMessage = error.localizedDescription
        }
    }

    func buildPostcardSnapshot() -> PostcardExportSnapshot {
        let catalog = engine.themeCatalog
        return PostcardExportSnapshot(
            title: titleText,
            bodyText: bodyText,
            documentDate: documentDate,
            renderSeed: currentDocument.unsignedRenderSeed,
            locationText: postcardLocation,
            recipient: postcardRecipient,
            addressText: postcardAddress,
            frontImage: postcardFrontImage,
            filterID: postcardFilterID,
            template: catalog.postcardTemplate(id: postcardLayoutID),
            paper: activePaper,
            ink: activeInk,
            fontScheme: activeFont,
            stamp: catalog.stamp(id: postcardStampID),
            postmark: catalog.postmark(id: postcardPostmarkID),
            decorations: decorationSnapshots
        )
    }

    // MARK: - Theme, Font & Sticker Decorations (Zero Text Loss)

    func selectTypewriter(_ typewriter: TypewriterThemeManifest) {
        activeTypewriter = typewriter
        currentDocument.typewriterID = typewriter.id
        settings.selectedTypewriterID = typewriter.id
        currentDocument.updatedAt = Date()
        engine.applyTypewriterTheme(typewriter)
        engine.soundEngine.play(.keyStrike, volumeScale: 0.9)
        engine.hapticEngine.play(.keyStrike)
        autoSaveCoordinator.saveImmediately()
    }

    func selectFont(_ font: FontSchemeManifest) {
        activeFont = font
        currentDocument.fontID = font.id
        settings.defaultFontID = font.id
        currentDocument.updatedAt = Date()
        autoSaveCoordinator.saveImmediately()
    }

    func addSticker(assetID: String, pageIndex: Int? = nil) {
        let targetPage = pageIndex ?? activeStickerPageIndex
        let countOnPage = decorations.filter { $0.pageIndex == targetPage }.count
        // Gentle staggered default drop point in upper-right corner so stickers don't pile directly on top of one another.
        let offset = Double(countOnPage % 5) * 0.05
        let startX = DecorationPlacementSnapshot.clampCoordinate(0.76 - offset)
        let startY = DecorationPlacementSnapshot.clampCoordinate(0.24 + offset)
        do {
            let added = try repository.addDecoration(
                assetID: assetID,
                pageIndex: targetPage,
                normalizedX: startX,
                normalizedY: startY,
                to: currentDocument
            )
            decorations.append(added)
            engine.hapticEngine.play(.keyStrike)
        } catch {
            exportErrorMessage = error.localizedDescription
        }
    }

    func updateDecoration(
        id: UUID,
        normalizedX: Double,
        normalizedY: Double,
        scale: Double,
        rotation: Double
    ) {
        guard let target = decorations.first(where: { $0.id == id }) else { return }
        target.normalizedX = DecorationPlacementSnapshot.clampCoordinate(normalizedX)
        target.normalizedY = DecorationPlacementSnapshot.clampCoordinate(normalizedY)
        target.scale = DecorationPlacementSnapshot.clampScale(scale)
        target.rotation = rotation
        currentDocument.updatedAt = Date()
        // Re-assign array to notify `@Observable` consumers immediately.
        decorations = decorations.sorted(by: { $0.zIndex < $1.zIndex })
        autoSaveCoordinator.scheduleSave()
    }

    func removeDecoration(id: UUID) {
        guard let target = decorations.first(where: { $0.id == id }) else { return }
        do {
            try repository.removeDecoration(target, from: currentDocument)
            decorations.removeAll(where: { $0.id == id })
        } catch {
            exportErrorMessage = error.localizedDescription
        }
    }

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

    // MARK: - Legacy Phase 1 Export Helper (retained for compatibility)

    func prepareExports() {
        autoSaveCoordinator.saveImmediately()
        isExporting = true
        exportErrorMessage = nil
        photoSaveFeedbackMessage = nil

        let moodText = mood.map { String(localized: String.LocalizationValue($0.localizationKey)) }
        let weatherText = weather.map { String(localized: String.LocalizationValue($0.localizationKey)) }

        let snapshot = ExportRenderSnapshot(
            title: titleText,
            bodyText: bodyText,
            documentDate: documentDate,
            renderSeed: currentDocument.unsignedRenderSeed,
            paper: activePaper,
            ink: activeInk,
            fontScheme: activeFont,
            moodLabel: moodText,
            weatherLabel: weatherText,
            tags: tags,
            decorations: decorationSnapshots
        )

        Task.detached(priority: .userInitiated) {
            do {
                let png = try DocumentRenderEngine.renderOriginalRatioPNG(snapshot: snapshot)
                let pdf = try DocumentRenderEngine.renderA4PDF(snapshot: snapshot)
                await MainActor.run {
                    self.exportedOutput = png
                    self.exportedPDFOutput = pdf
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

    private func ensureJournalMetadata() -> JournalMetadata {
        if let existing = currentDocument.journalMetadata { return existing }
        let created = JournalMetadata(documentID: currentDocument.id, document: currentDocument)
        currentDocument.journalMetadata = created
        return created
    }

    private func ensureLetterMetadata() -> LetterMetadata {
        if let existing = currentDocument.letterMetadata { return existing }
        let created = LetterMetadata(documentID: currentDocument.id, document: currentDocument)
        currentDocument.letterMetadata = created
        return created
    }

    private func ensurePostcardMetadata() -> PostcardMetadata {
        if let existing = currentDocument.postcardMetadata { return existing }
        let created = PostcardMetadata(documentID: currentDocument.id, document: currentDocument)
        currentDocument.postcardMetadata = created
        return created
    }

    private func syncCorrespondenceFields(from document: Document) {
        if let lm = document.letterMetadata {
            letterRecipient = lm.recipient
            letterSender = lm.sender
            letterSignature = lm.signature
            letterTemplateID = lm.templateID
        } else {
            letterRecipient = ""
            letterSender = ""
            letterSignature = ""
            letterTemplateID = "tpl_blank"
        }

        if let pm = document.postcardMetadata {
            postcardLayoutID = pm.layoutID
            postcardLocation = pm.locationText
            postcardRecipient = pm.recipient
            postcardAddress = pm.addressText
            postcardFilterID = pm.filterID
            postcardStampID = pm.stampID
            postcardPostmarkID = pm.postmarkID
            if let fid = pm.frontImageID,
               let att = (document.attachments ?? []).first(where: { $0.id == fid }) {
                postcardFrontImage = fileStorage.loadImage(relativePath: att.localFilePath)
            } else if let first = (document.attachments ?? []).first {
                postcardFrontImage = fileStorage.loadImage(relativePath: first.localFilePath)
            } else {
                postcardFrontImage = nil
            }
            // Start on Front if no photo chosen yet; otherwise start ready to write on Back if front exists.
            editingPostcardFront = (postcardFrontImage == nil)
        } else {
            postcardFrontImage = nil
            editingPostcardFront = false
        }
    }

    private func loadDocument(_ document: Document, playLoadAnimation: Bool, reduceMotion: Bool) {
        currentDocument = document
        titleText = document.title
        bodyText = document.bodyText
        documentDate = document.documentDate
        isFavorite = document.isFavorite
        mood = document.journalMetadata?.mood
        weather = document.journalMetadata?.weather
        tags = document.journalMetadata?.tags ?? []
        promptID = document.journalMetadata?.promptID
        attachments = (document.attachments ?? []).sorted(by: { $0.sortOrder < $1.sortOrder })
        decorations = (document.decorations ?? []).sorted(by: { $0.zIndex < $1.zIndex })

        let catalog = engine.themeCatalog
        activeTypewriter = catalog.typewriter(id: document.typewriterID)
        activePaper = catalog.paper(id: document.paperID)
        activeInk = catalog.ink(id: document.inkID)
        activeFont = catalog.fontScheme(id: document.fontID)
        engine.applyTypewriterTheme(activeTypewriter)

        syncCorrespondenceFields(from: document)

        if playLoadAnimation {
            engine.triggerPaperLoad(reduceMotion: reduceMotion)
        }
    }

    private func persistCurrentDocument() throws {
        currentDocument.title = titleText
        currentDocument.bodyText = bodyText
        currentDocument.documentDate = documentDate
        currentDocument.isFavorite = isFavorite
        currentDocument.paperID = activePaper.id
        currentDocument.inkID = activeInk.id
        currentDocument.typewriterID = activeTypewriter.id
        currentDocument.fontID = activeFont.id

        switch currentDocument.documentType {
        case .journal:
            let meta = ensureJournalMetadata()
            meta.mood = mood
            meta.weather = weather
            meta.tags = tags
            meta.promptID = promptID
        case .letter:
            let meta = ensureLetterMetadata()
            meta.recipient = letterRecipient
            meta.sender = letterSender
            meta.signature = letterSignature
            meta.templateID = letterTemplateID
        case .postcard:
            let meta = ensurePostcardMetadata()
            meta.layoutID = postcardLayoutID
            meta.locationText = postcardLocation
            meta.recipient = postcardRecipient
            meta.addressText = postcardAddress
            meta.filterID = postcardFilterID
            meta.stampID = postcardStampID
            meta.postmarkID = postcardPostmarkID
        }

        currentDocument.updatedAt = Date()
        try repository.save()
    }
}
