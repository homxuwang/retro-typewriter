import SwiftUI

/// Live 3:2 Postcard Front Canvas backed by the exact same `CorrespondenceRenderEngine.drawPostcardFront`
/// renderer used for offscreen exports (100% WYSIWYG parity).
struct PostcardFrontLiveView: View {
    let snapshot: PostcardExportSnapshot

    var body: some View {
        Canvas { canvasContext, size in
            canvasContext.withCGContext { cg in
                let scaleX = size.width / CorrespondenceRenderEngine.postcardLogicalSize.width
                let scaleY = size.height / CorrespondenceRenderEngine.postcardLogicalSize.height
                cg.saveGState()
                cg.scaleBy(x: scaleX, y: scaleY)
                CorrespondenceRenderEngine.drawPostcardFront(
                    snapshot: snapshot,
                    in: cg,
                    rect: CGRect(origin: .zero, size: CorrespondenceRenderEngine.postcardLogicalSize)
                )
                cg.restoreGState()
            }
        }
        .aspectRatio(1.5, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radii.paper))
        .overlay(
            RoundedRectangle(cornerRadius: DesignTokens.Radii.paper)
                .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.8)
        )
        .analogPaperShadow(lifted: true)
    }
}

/// Live 3:2 Postcard Back Canvas backed by `CorrespondenceRenderEngine.drawPostcardBack`.
struct PostcardBackLiveView: View {
    let snapshot: PostcardExportSnapshot

    var body: some View {
        Canvas { canvasContext, size in
            canvasContext.withCGContext { cg in
                let scaleX = size.width / CorrespondenceRenderEngine.postcardLogicalSize.width
                let scaleY = size.height / CorrespondenceRenderEngine.postcardLogicalSize.height
                cg.saveGState()
                cg.scaleBy(x: scaleX, y: scaleY)
                CorrespondenceRenderEngine.drawPostcardBack(
                    snapshot: snapshot,
                    in: cg,
                    rect: CGRect(origin: .zero, size: CorrespondenceRenderEngine.postcardLogicalSize)
                )
                cg.restoreGState()
            }
        }
        .aspectRatio(1.5, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radii.paper))
        .overlay(
            RoundedRectangle(cornerRadius: DesignTokens.Radii.paper)
                .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.8)
        )
        .analogPaperShadow(lifted: true)
    }
}

/// Double-sided Postcard preview with 3D Y-axis flip (degrading smoothly to crossfade under Reduce Motion).
struct PostcardPreviewView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let document: Document
    let environment: AppEnvironment
    let router: AppRouter

    @State private var showingBack: Bool = false
    @State private var showingExportSheet: Bool = false
    @State private var showingDeleteConfirm: Bool = false
    @State private var isFavorite: Bool = false
    @State private var refreshToken: Int = 0

    var body: some View {
        let snapshot = buildSnapshot()

        VStack(spacing: 0) {
            Spacer()

            VStack(spacing: DesignTokens.Spacing.md) {
                // Interactive 3D Flip Stage
                ZStack {
                    if reduceMotion {
                        if showingBack {
                            PostcardBackLiveView(snapshot: snapshot)
                                .transition(.opacity)
                        } else {
                            PostcardFrontLiveView(snapshot: snapshot)
                                .transition(.opacity)
                        }
                    } else {
                        PostcardFrontLiveView(snapshot: snapshot)
                            .opacity(showingBack ? 0 : 1)
                            .rotation3DEffect(.degrees(showingBack ? 180 : 0), axis: (x: 0, y: 1, z: 0), perspective: 0.45)

                        PostcardBackLiveView(snapshot: snapshot)
                            .opacity(showingBack ? 1 : 0)
                            .rotation3DEffect(.degrees(showingBack ? 0 : -180), axis: (x: 0, y: 1, z: 0), perspective: 0.45)
                    }
                }
                .id(refreshToken)
                .padding(.horizontal, DesignTokens.Spacing.md)
                .frame(maxWidth: 560)
                .onTapGesture {
                    flipPostcard()
                }

                // Flip Button
                Button {
                    flipPostcard()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 13, weight: .medium))
                        Text(LocalizedStringKey(showingBack ? "postcard.action.show_front" : "postcard.action.show_back"))
                            .font(DesignTokens.Typography.uiCallout.weight(.medium))
                    }
                    .foregroundStyle(DesignTokens.Colors.warmBrown)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(
                        Capsule()
                            .fill(DesignTokens.Colors.surfaceElevated)
                            .overlay(
                                Capsule()
                                    .stroke(DesignTokens.Colors.warmBrown.opacity(0.45), lineWidth: 0.9)
                            )
                    )
                }
                .buttonStyle(.plain)
            }

            Spacer()

            // Bottom Action Bar
            HStack {
                barButton(icon: "pencil", key: "journal.action.edit") {
                    router.presentEditor(for: document)
                }
                Spacer()
                barButton(
                    icon: isFavorite ? "heart.fill" : "heart",
                    key: "journal.action.favorite",
                    tint: isFavorite ? DesignTokens.Colors.vintageBurgundy : DesignTokens.Colors.inkPrimaryUI
                ) {
                    document.isFavorite.toggle()
                    isFavorite = document.isFavorite
                    try? environment.documentRepository.save()
                    router.notifyDataChanged()
                }
                Spacer()
                barButton(icon: "square.and.arrow.up", key: "editor.action.export") {
                    showingExportSheet = true
                }
                Spacer()
                barButton(icon: "trash", key: "editor.action.delete", tint: DesignTokens.Colors.destructiveRust) {
                    showingDeleteConfirm = true
                }
            }
            .padding(.horizontal, DesignTokens.Spacing.lg)
            .padding(.vertical, DesignTokens.Spacing.xs)
            .background(
                DesignTokens.Colors.surfaceElevated
                    .overlay(alignment: .top) {
                        Rectangle().fill(DesignTokens.Colors.hairlineDivider).frame(height: 0.6)
                    }
            )
        }
        .background(DesignTokens.Colors.deskBackground.ignoresSafeArea())
        .navigationTitle(Text("postcard.preview.title"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            isFavorite = document.isFavorite
        }
        .onChange(of: router.dataRevision) { _, _ in
            isFavorite = document.isFavorite
            refreshToken &+= 1
        }
        .sheet(isPresented: $showingExportSheet) {
            CorrespondenceExportSheet(document: document, environment: environment)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .alert(String(localized: "drafts.delete.confirm.title"), isPresented: $showingDeleteConfirm) {
            Button(String(localized: "editor.action.cancel"), role: .cancel) {}
            Button(String(localized: "editor.action.delete"), role: .destructive) {
                try? environment.documentRepository.delete(document)
                router.notifyDataChanged()
                dismiss()
            }
        } message: {
            Text("drafts.delete.confirm.message")
        }
    }

    private func flipPostcard() {
        environment.typewriterEngine.soundEngine.play(.platenRoll, volumeScale: 0.45)
        environment.typewriterEngine.hapticEngine.play(.keyStrike)
        withAnimation(reduceMotion ? .easeInOut(duration: 0.22) : .spring(response: 0.52, dampingFraction: 0.84)) {
            showingBack.toggle()
        }
    }

    private func barButton(
        icon: String,
        key: String,
        tint: Color = DesignTokens.Colors.inkPrimaryUI,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: icon).font(.system(size: 16))
                Text(LocalizedStringKey(key)).font(DesignTokens.Typography.monoCaption)
            }
            .foregroundStyle(tint)
            .frame(minWidth: 44, minHeight: 44)
        }
        .buttonStyle(.plain)
    }

    private func buildSnapshot() -> PostcardExportSnapshot {
        let catalog = ThemeCatalog.shared
        let meta = document.postcardMetadata
        let template = catalog.postcardTemplate(id: meta?.layoutID ?? "pc_classic")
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

        return PostcardExportSnapshot(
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
            paper: catalog.paper(id: document.paperID),
            ink: catalog.ink(id: document.inkID),
            fontScheme: catalog.fontScheme(id: document.fontID),
            stamp: catalog.stamp(id: meta?.stampID ?? "stamp_botanical_fern"),
            postmark: catalog.postmark(id: meta?.postmarkID ?? "postmark_circle_waves"),
            decorations: (document.decorations ?? [])
                .sorted(by: { $0.zIndex < $1.zIndex })
                .map { DecorationPlacementSnapshot(placement: $0) }
        )
    }
}
