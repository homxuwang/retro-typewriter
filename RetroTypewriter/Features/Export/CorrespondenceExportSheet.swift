import Photos
import SwiftUI
import UniformTypeIdentifiers

struct ExportableJPEGTransfer: Transferable {
    let jpegData: Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .jpeg) { item in
            item.jpegData
        }
        .suggestedFileName("RetroTypewriter.jpg")
    }
}

enum StandardExportMode: String, CaseIterable, Identifiable {
    case original
    case social4x5
    case a4PDF

    var id: String { rawValue }

    var localizationKey: String {
        switch self {
        case .original: return "export.mode.original"
        case .social4x5: return "export.mode.4x5"
        case .a4PDF: return "export.format.pdf"
        }
    }
}

enum PostcardExportMode: String, CaseIterable, Identifiable {
    case front
    case back
    case combined
    case dualPagePDF

    var id: String { rawValue }

    var localizationKey: String {
        switch self {
        case .front: return "export.postcard.front"
        case .back: return "export.postcard.back"
        case .combined: return "export.postcard.combined"
        case .dualPagePDF: return "export.postcard.pdf"
        }
    }
}

/// Unified offscreen Export Preview sheet for Journal, Letter, and Postcard documents.
/// Supports PNG, JPEG, 4:5 Social Card, Multi-page A4 PDF, and Postcard Front/Back/Combined/Dual-Page PDF.
struct CorrespondenceExportSheet: View {
    @Environment(\.dismiss) private var dismiss

    let document: Document
    let environment: AppEnvironment

    @State private var standardMode: StandardExportMode = .original
    @State private var postcardMode: PostcardExportMode = .combined
    @State private var imageEncoding: ImageExportEncoding = .png

    @State private var renderedImage: RenderedImageOutput?
    @State private var renderedPDF: RenderedPDFOutput?
    @State private var isRendering: Bool = false
    @State private var errorMessage: String?
    @State private var saveFeedbackMessage: String?

    private var isPostcard: Bool { document.documentType == .postcard }
    private var isPDFSelected: Bool {
        isPostcard ? (postcardMode == .dualPagePDF) : (standardMode == .a4PDF)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: DesignTokens.Spacing.sm) {
                modePickerBar

                if !isPDFSelected {
                    Picker("", selection: $imageEncoding) {
                        Text("PNG").tag(ImageExportEncoding.png)
                        Text("JPEG").tag(ImageExportEncoding.jpeg)
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 170)
                    .onChange(of: imageEncoding) { _, _ in
                        renderCurrentSelection()
                    }
                }

                previewStage

                if let saveFeedbackMessage {
                    Text(saveFeedbackMessage)
                        .font(DesignTokens.Typography.uiCaption)
                        .foregroundStyle(DesignTokens.Colors.warmBrown)
                }

                bottomActionButtons
            }
            .background(DesignTokens.Colors.deskBackground)
            .navigationTitle(Text("export.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(String(localized: "editor.action.done")) {
                        dismiss()
                    }
                    .foregroundStyle(DesignTokens.Colors.warmBrown)
                }
            }
            .onAppear {
                renderCurrentSelection()
            }
        }
    }

    @ViewBuilder
    private var modePickerBar: some View {
        if isPostcard {
            Picker("", selection: $postcardMode) {
                ForEach(PostcardExportMode.allCases) { mode in
                    Text(LocalizedStringKey(mode.localizationKey)).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, DesignTokens.Spacing.md)
            .padding(.top, DesignTokens.Spacing.xs)
            .onChange(of: postcardMode) { _, _ in
                renderCurrentSelection()
            }
        } else {
            Picker("", selection: $standardMode) {
                ForEach(StandardExportMode.allCases) { mode in
                    Text(LocalizedStringKey(mode.localizationKey)).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, DesignTokens.Spacing.md)
            .padding(.top, DesignTokens.Spacing.xs)
            .onChange(of: standardMode) { _, _ in
                renderCurrentSelection()
            }
        }
    }

    @ViewBuilder
    private var previewStage: some View {
        if isRendering {
            Spacer()
            ProgressView()
                .tint(DesignTokens.Colors.warmBrown)
            Spacer()
        } else if let errorMessage {
            Spacer()
            Text(errorMessage)
                .font(DesignTokens.Typography.uiBody)
                .foregroundStyle(DesignTokens.Colors.destructiveRust)
                .padding()
            Spacer()
        } else if let renderedImage {
            ScrollView {
                VStack(spacing: DesignTokens.Spacing.xs) {
                    Image(uiImage: renderedImage.image)
                        .resizable()
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radii.paper))
                        .analogPaperShadow(lifted: true)
                        .padding(.horizontal, DesignTokens.Spacing.lg)
                        .padding(.top, DesignTokens.Spacing.xs)

                    if isPDFSelected, let pdf = renderedPDF {
                        Text("\(pdf.pageCount) PDF")
                            .font(DesignTokens.Typography.monoCaption)
                            .foregroundStyle(DesignTokens.Colors.secondaryText)
                    } else {
                        Text("\(Int(renderedImage.pixelSize.width)) × \(Int(renderedImage.pixelSize.height)) px · \(imageEncoding.rawValue.uppercased())")
                            .font(DesignTokens.Typography.monoCaption)
                            .foregroundStyle(DesignTokens.Colors.secondaryText)
                    }
                }
            }
        } else {
            Spacer()
        }
    }

    private var bottomActionButtons: some View {
        HStack(spacing: DesignTokens.Spacing.sm) {
            if !isPDFSelected, let imgOut = renderedImage {
                Button {
                    saveImageToPhotos(data: imgOut.data)
                } label: {
                    Label(String(localized: "export.action.save_photos"), systemImage: "photo.badge.arrow.down")
                        .font(DesignTokens.Typography.uiCallout.weight(.medium))
                        .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(
                            RoundedRectangle(cornerRadius: DesignTokens.Radii.button, style: .continuous)
                                .fill(DesignTokens.Colors.surfaceElevated)
                                .overlay(
                                    RoundedRectangle(cornerRadius: DesignTokens.Radii.button, style: .continuous)
                                        .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 1)
                                )
                        )
                }
                .buttonStyle(.plain)

                if imageEncoding == .png {
                    ShareLink(
                        item: ExportablePNGTransfer(pngData: imgOut.data),
                        preview: SharePreview(shareTitle, image: Image(uiImage: imgOut.image))
                    ) {
                        shareButtonLabel(key: "export.action.share", icon: "square.and.arrow.up")
                    }
                } else {
                    ShareLink(
                        item: ExportableJPEGTransfer(jpegData: imgOut.data),
                        preview: SharePreview(shareTitle, image: Image(uiImage: imgOut.image))
                    ) {
                        shareButtonLabel(key: "export.action.share_jpeg", icon: "square.and.arrow.up")
                    }
                }
            } else if let pdfOut = renderedPDF {
                ShareLink(
                    item: ExportablePDFTransfer(pdfData: pdfOut.pdfData),
                    preview: SharePreview(shareTitle)
                ) {
                    shareButtonLabel(key: "export.action.share_pdf", icon: "doc.richtext")
                }
            }
        }
        .padding(.horizontal, DesignTokens.Spacing.md)
        .padding(.bottom, DesignTokens.Spacing.md)
    }

    private func shareButtonLabel(key: String, icon: String) -> some View {
        Label(String(localized: String.LocalizationValue(key)), systemImage: icon)
            .font(DesignTokens.Typography.uiCallout.weight(.medium))
            .foregroundStyle(DesignTokens.Colors.paperIvory)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(
                RoundedRectangle(cornerRadius: DesignTokens.Radii.button, style: .continuous)
                    .fill(DesignTokens.Colors.warmBrown)
            )
    }

    private var shareTitle: String {
        let trimmed = document.title.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Retro Typewriter" : trimmed
    }

    // MARK: - Offscreen Rendering Dispatch

    private func renderCurrentSelection() {
        isRendering = true
        errorMessage = nil
        saveFeedbackMessage = nil

        let catalog = ThemeCatalog.shared
        let paper = catalog.paper(id: document.paperID)
        let ink = catalog.ink(id: document.inkID)
        let font = catalog.fontScheme(id: document.fontID)
        let encoding = imageEncoding
        let decorationSnapshots = (document.decorations ?? [])
            .sorted(by: { $0.zIndex < $1.zIndex })
            .map { DecorationPlacementSnapshot(placement: $0) }

        if document.documentType == .postcard {
            let meta = document.postcardMetadata
            let template = catalog.postcardTemplate(id: meta?.layoutID ?? "pc_classic")
            let stamp = catalog.stamp(id: meta?.stampID ?? "stamp_botanical_fern")
            let postmark = catalog.postmark(id: meta?.postmarkID ?? "postmark_circle_waves")
            let frontImg: UIImage? = {
                if let fid = meta?.frontImageID,
                   let att = document.attachments?.first(where: { $0.id == fid }) {
                    return environment.fileStorage.loadImage(relativePath: att.localFilePath)
                }
                if let first = document.attachments?.first {
                    return environment.fileStorage.loadImage(relativePath: first.localFilePath)
                }
                return nil
            }()

            let snapshot = PostcardExportSnapshot(
                title: document.title,
                bodyText: document.bodyText,
                documentDate: document.documentDate,
                renderSeed: document.unsignedRenderSeed,
                locationText: meta?.locationText ?? "",
                recipient: meta?.recipient ?? "",
                addressText: meta?.addressText ?? "",
                frontImage: frontImg,
                filterID: meta?.filterID ?? template.defaultFilterID,
                template: template,
                paper: paper,
                ink: ink,
                fontScheme: font,
                stamp: stamp,
                postmark: postmark,
                decorations: decorationSnapshots
            )
            let selectedPostcardMode = postcardMode

            Task.detached(priority: .userInitiated) {
                do {
                    let imgOut: RenderedImageOutput
                    var pdfOut: RenderedPDFOutput? = nil
                    switch selectedPostcardMode {
                    case .front:
                        imgOut = try CorrespondenceRenderEngine.renderPostcardFront(snapshot: snapshot, encoding: encoding)
                    case .back:
                        imgOut = try CorrespondenceRenderEngine.renderPostcardBack(snapshot: snapshot, encoding: encoding)
                    case .combined:
                        imgOut = try CorrespondenceRenderEngine.renderPostcardCombined(snapshot: snapshot, encoding: encoding)
                    case .dualPagePDF:
                        imgOut = try CorrespondenceRenderEngine.renderPostcardCombined(snapshot: snapshot, encoding: .png)
                        pdfOut = try CorrespondenceRenderEngine.renderPostcardDualPagePDF(snapshot: snapshot)
                    }
                    let finalPDF = pdfOut
                    await MainActor.run {
                        self.renderedImage = imgOut
                        self.renderedPDF = finalPDF
                        self.isRendering = false
                    }
                } catch {
                    await MainActor.run {
                        self.errorMessage = error.localizedDescription
                        self.isRendering = false
                    }
                }
            }
        } else if document.documentType == .letter {
            let meta = document.letterMetadata
            let snapshot = LetterExportSnapshot(
                title: document.title,
                bodyText: document.bodyText,
                documentDate: document.documentDate,
                renderSeed: document.unsignedRenderSeed,
                recipient: meta?.recipient ?? "",
                sender: meta?.sender ?? "",
                signature: meta?.signature ?? "",
                paper: paper,
                ink: ink,
                fontScheme: font,
                decorations: decorationSnapshots
            )
            let selectedMode = standardMode

            Task.detached(priority: .userInitiated) {
                do {
                    let imgOut: RenderedImageOutput
                    var pdfOut: RenderedPDFOutput? = nil
                    switch selectedMode {
                    case .original:
                        imgOut = try CorrespondenceRenderEngine.renderLetterImage(snapshot: snapshot, aspectRatio: .original, encoding: encoding)
                    case .social4x5:
                        imgOut = try CorrespondenceRenderEngine.renderLetterImage(snapshot: snapshot, aspectRatio: .portrait4x5, encoding: encoding)
                    case .a4PDF:
                        imgOut = try CorrespondenceRenderEngine.renderLetterImage(snapshot: snapshot, aspectRatio: .original, encoding: .png)
                        pdfOut = try CorrespondenceRenderEngine.renderLetterA4PDF(snapshot: snapshot)
                    }
                    let finalPDF = pdfOut
                    await MainActor.run {
                        self.renderedImage = imgOut
                        self.renderedPDF = finalPDF
                        self.isRendering = false
                    }
                } catch {
                    await MainActor.run {
                        self.errorMessage = error.localizedDescription
                        self.isRendering = false
                    }
                }
            }
        } else {
            let moodText = document.journalMetadata?.mood.map { String(localized: String.LocalizationValue($0.localizationKey)) }
            let weatherText = document.journalMetadata?.weather.map { String(localized: String.LocalizationValue($0.localizationKey)) }
            let snapshot = ExportRenderSnapshot(
                title: document.title,
                bodyText: document.bodyText,
                documentDate: document.documentDate,
                renderSeed: document.unsignedRenderSeed,
                paper: paper,
                ink: ink,
                fontScheme: font,
                moodLabel: moodText,
                weatherLabel: weatherText,
                tags: document.journalMetadata?.tags ?? [],
                decorations: decorationSnapshots
            )
            let selectedMode = standardMode

            Task.detached(priority: .userInitiated) {
                do {
                    let imgOut: RenderedImageOutput
                    var pdfOut: RenderedPDFOutput? = nil
                    switch selectedMode {
                    case .original:
                        let pngOut = try DocumentRenderEngine.renderOriginalRatioPNG(snapshot: snapshot, exportScale: 3.0)
                        let encodedData = (encoding == .png) ? pngOut.pngData : (pngOut.image.jpegData(compressionQuality: 0.92) ?? pngOut.pngData)
                        imgOut = RenderedImageOutput(image: pngOut.image, data: encodedData, encoding: encoding, pixelSize: pngOut.pixelSize)
                    case .social4x5:
                        imgOut = try CorrespondenceRenderEngine.renderSocial4x5(snapshot: snapshot, encoding: encoding)
                    case .a4PDF:
                        let pngOut = try DocumentRenderEngine.renderOriginalRatioPNG(snapshot: snapshot, exportScale: 2.0)
                        imgOut = RenderedImageOutput(image: pngOut.image, data: pngOut.pngData, encoding: .png, pixelSize: pngOut.pixelSize)
                        pdfOut = try DocumentRenderEngine.renderA4PDF(snapshot: snapshot)
                    }
                    let finalPDF = pdfOut
                    await MainActor.run {
                        self.renderedImage = imgOut
                        self.renderedPDF = finalPDF
                        self.isRendering = false
                    }
                } catch {
                    await MainActor.run {
                        self.errorMessage = error.localizedDescription
                        self.isRendering = false
                    }
                }
            }
        }
    }

    private func saveImageToPhotos(data: Data) {
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else {
                Task { @MainActor in
                    saveFeedbackMessage = String(localized: "export.saved.denied")
                }
                return
            }
            PHPhotoLibrary.shared().performChanges({
                let request = PHAssetCreationRequest.forAsset()
                request.addResource(with: .photo, data: data, options: nil)
            }) { success, error in
                Task { @MainActor in
                    if success {
                        environment.typewriterEngine.hapticEngine.play(.completion)
                        saveFeedbackMessage = String(localized: "export.saved.success")
                    } else {
                        saveFeedbackMessage = error?.localizedDescription ?? String(localized: "editor.status.error")
                    }
                }
            }
        }
    }
}
