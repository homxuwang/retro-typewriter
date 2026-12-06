import CoreText
import SwiftUI
import UIKit

/// Read-only deterministic ink canvas for `JournalDetailView` so opened entries display
/// identical per-glyph ink variations to both the editor and exported PNG/PDF.
struct DeterministicInkBodyView: UIViewRepresentable {
    let text: String
    let renderSeed: UInt64
    let inkTheme: InkThemeManifest
    let fontScheme: FontSchemeManifest
    let width: CGFloat

    func makeUIView(context: Context) -> DeterministicInkUIView {
        let view = DeterministicInkUIView()
        view.backgroundColor = .clear
        return view
    }

    func updateUIView(_ uiView: DeterministicInkUIView, context: Context) {
        uiView.configure(
            text: text,
            renderSeed: renderSeed,
            inkTheme: inkTheme,
            fontScheme: fontScheme,
            targetWidth: width
        )
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: DeterministicInkUIView, context: Context) -> CGSize? {
        let targetWidth = max(120, proposal.width ?? width)
        let height = uiView.measureHeight(forWidth: targetWidth)
        return CGSize(width: targetWidth, height: max(40, height))
    }
}

final class DeterministicInkUIView: UIView {
    private var text: String = ""
    private var renderSeed: UInt64 = 1
    private var inkTheme: InkThemeManifest?
    private var fontScheme: FontSchemeManifest?
    private var cachedAttributed: NSAttributedString?

    func configure(
        text: String,
        renderSeed: UInt64,
        inkTheme: InkThemeManifest,
        fontScheme: FontSchemeManifest,
        targetWidth: CGFloat
    ) {
        self.text = text
        self.renderSeed = renderSeed
        self.inkTheme = inkTheme
        self.fontScheme = fontScheme
        self.cachedAttributed = InkRenderEngine.makeAttributedString(
            text: text,
            fontScheme: fontScheme,
            inkTheme: inkTheme
        )
        invalidateIntrinsicContentSize()
        setNeedsDisplay()
    }

    func measureHeight(forWidth width: CGFloat) -> CGFloat {
        guard let attributed = cachedAttributed, attributed.length > 0 else { return 40 }
        let framesetter = CTFramesetterCreateWithAttributedString(attributed)
        let size = CTFramesetterSuggestFrameSizeWithConstraints(
            framesetter,
            CFRange(location: 0, length: attributed.length),
            nil,
            CGSize(width: width, height: CGFloat.greatestFiniteMagnitude),
            nil
        )
        return ceil(size.height) + 12
    }

    override func draw(_ rect: CGRect) {
        guard let context = UIGraphicsGetCurrentContext(),
              let attributed = cachedAttributed,
              let inkTheme,
              attributed.length > 0 else {
            return
        }

        let framesetter = CTFramesetterCreateWithAttributedString(attributed)
        let boxHeight = max(rect.height, measureHeight(forWidth: bounds.width))
        let path = CGPath(rect: CGRect(x: 0, y: 0, width: bounds.width, height: boxHeight), transform: nil)
        let frame = CTFramesetterCreateFrame(framesetter, CFRange(location: 0, length: attributed.length), path, nil)

        let lines = CTFrameGetLines(frame) as! [CTLine]
        var origins = [CGPoint](repeating: .zero, count: lines.count)
        CTFrameGetLineOrigins(frame, CFRange(location: 0, length: lines.count), &origins)

        let sourceNSString = text as NSString
        for index in 0..<lines.count {
            let line = lines[index]
            let lineRange = CTLineGetStringRange(line)
            let baselineY = boxHeight - origins[index].y
            InkRenderEngine.drawDeterministicLine(
                line,
                in: context,
                baselineOrigin: CGPoint(x: origins[index].x, y: baselineY),
                utf16LineStart: lineRange.location,
                sourceNSString: sourceNSString,
                inkTheme: inkTheme,
                renderSeed: renderSeed,
                scale: 1.0
            )
        }
    }
}

/// Complete Journal entry reading, sharing, duplicating, editing, and deleting screen.
struct JournalDetailView: View {
    @Environment(\.dismiss) private var dismiss

    let document: Document
    let environment: AppEnvironment
    let router: AppRouter

    @State private var showingDeleteConfirm = false
    @State private var showingExportSheet = false
    @State private var isFavorite: Bool = false
    @State private var refreshToken: Int = 0

    private let catalog = ThemeCatalog.shared

    var body: some View {
        let paper = catalog.paper(id: document.paperID)
        let ink = catalog.ink(id: document.inkID)
        let font = catalog.fontScheme(id: document.fontID)
        let attachments = (document.attachments ?? []).sorted(by: { $0.sortOrder < $1.sortOrder })
        let tags = document.journalMetadata?.tags ?? []

        VStack(spacing: 0) {
            ScrollView {
                GeometryReader { proxy in
                    Color.clear.preference(key: WidthPreferenceKey.self, value: proxy.size.width)
                }
                .frame(height: 0)

                VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                    // Header metadata stamps
                    HStack(spacing: DesignTokens.Spacing.xs) {
                        Text(formattedDate)
                            .font(DesignTokens.Typography.monoCaption)
                            .tracking(1.1)
                            .foregroundStyle(Color(hex: ink.hexColor).opacity(0.62))

                        Spacer()

                        if let mood = document.journalMetadata?.mood {
                            MoodBadgeView(mood: mood)
                        }
                        if let weather = document.journalMetadata?.weather {
                            WeatherBadgeView(weather: weather)
                        }
                    }

                    if !document.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Text(document.title)
                            .font(DesignTokens.Typography.editorialTitle)
                            .foregroundStyle(Color(hex: ink.hexColor))
                    }

                    Rectangle()
                        .fill(Color(hex: paper.ruleColorHex).opacity(0.75))
                        .frame(height: 0.8)

                    // Deterministic ink body rendering
                    DeterministicInkBodyView(
                        text: document.bodyText.isEmpty ? String(localized: "editor.placeholder") : document.bodyText,
                        renderSeed: document.unsignedRenderSeed,
                        inkTheme: ink,
                        fontScheme: font,
                        width: max(220, measuredPaperWidth - 52)
                    )
                    .id(refreshToken)

                    // Tags row
                    if !tags.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: DesignTokens.Spacing.xs) {
                                ForEach(tags, id: \.self) { tag in
                                    Text("#\(tag)")
                                        .font(DesignTokens.Typography.monoCaption)
                                        .foregroundStyle(DesignTokens.Colors.warmBrown)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(
                                            Capsule()
                                                .fill(DesignTokens.Colors.sageAccent.opacity(0.18))
                                        )
                                }
                            }
                        }
                    }

                    // Taped Polaroid photo gallery
                    if !attachments.isEmpty {
                        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                            ForEach(attachments, id: \.id) { att in
                                if let uiImage = environment.fileStorage.loadImage(relativePath: att.localFilePath) {
                                    Image(uiImage: uiImage)
                                        .resizable()
                                        .scaledToFit()
                                        .padding(8)
                                        .padding(.bottom, 16)
                                        .background(Color.white)
                                        .clipShape(RoundedRectangle(cornerRadius: 3))
                                        .shadow(color: DesignTokens.Colors.shadowTint.opacity(0.14), radius: 8, y: 4)
                                }
                            }
                        }
                        .padding(.top, DesignTokens.Spacing.sm)
                    }
                }
                .padding(26)
                .background(
                    PaperSurfaceView(
                        paper: paper,
                        lineHeight: FontSchemeResolver.lineHeightStep(for: font),
                        topInset: 92,
                        leftMarginX: 26
                    )
                    .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radii.paper))
                )
                .overlay {
                    StickerCanvasOverlay(
                        placements: (document.decorations ?? []).map { DecorationPlacementSnapshot(placement: $0) },
                        pageIndex: 0,
                        isInteractive: false
                    )
                    .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radii.paper))
                }
                .overlay(
                    RoundedRectangle(cornerRadius: DesignTokens.Radii.paper)
                        .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.7)
                )
                .analogPaperShadow()
                .padding(DesignTokens.Spacing.md)
                .frame(maxWidth: DesignTokens.Spacing.maxEditorialWidth)
                .frame(maxWidth: .infinity)
            }

            bottomActionBar
        }
        .background(DesignTokens.Colors.deskBackground.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .onPreferenceChange(WidthPreferenceKey.self) { width in
            if width > 100 {
                measuredPaperWidth = min(width - 32, DesignTokens.Spacing.maxEditorialWidth)
            }
        }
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

    @State private var measuredPaperWidth: CGFloat = 340

    private var bottomActionBar: some View {
        HStack {
            detailBarButton(icon: "pencil", labelKey: "journal.action.edit") {
                router.presentEditor(for: document)
            }

            Spacer()

            detailBarButton(
                icon: isFavorite ? "heart.fill" : "heart",
                labelKey: "journal.action.favorite",
                tint: isFavorite ? DesignTokens.Colors.vintageBurgundy : DesignTokens.Colors.inkPrimaryUI
            ) {
                document.isFavorite.toggle()
                isFavorite = document.isFavorite
                try? environment.documentRepository.save()
                router.notifyDataChanged()
            }

            Spacer()

            detailBarButton(icon: "doc.on.doc", labelKey: "journal.action.duplicate") {
                if let copy = try? environment.documentRepository.duplicate(document) {
                    router.notifyDataChanged()
                    router.presentEditor(for: copy)
                }
            }

            Spacer()

            detailBarButton(icon: "square.and.arrow.up", labelKey: "editor.action.export") {
                showingExportSheet = true
            }

            Spacer()

            detailBarButton(
                icon: "trash",
                labelKey: "editor.action.delete",
                tint: DesignTokens.Colors.destructiveRust
            ) {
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

    private func detailBarButton(
        icon: String,
        labelKey: String,
        tint: Color = DesignTokens.Colors.inkPrimaryUI,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .regular))
                Text(LocalizedStringKey(labelKey))
                    .font(DesignTokens.Typography.monoCaption)
            }
            .foregroundStyle(tint)
            .frame(minWidth: 44, minHeight: 44)
        }
        .buttonStyle(.plain)
    }

    private var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMM dd, yyyy"
        return formatter.string(from: document.documentDate).uppercased()
    }
}

private struct WidthPreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat = 340
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}
