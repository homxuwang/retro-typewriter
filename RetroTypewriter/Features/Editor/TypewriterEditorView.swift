import SwiftUI

/// Unified immersive typewriter editor for Phase 1 (and foundation for Journal/Letters/Postcards).
struct TypewriterEditorView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    @State var viewModel: TypewriterEditorViewModel
    @State private var showingSettingsSheet = false
    @State private var showingPagesSheet = false
    @State private var showingExportSheet = false

    var body: some View {
        ZStack {
            DesignTokens.Colors.deskBackground
                .ignoresSafeArea()

            VStack(spacing: 0) {
                topEditorialBar
                    .padding(.horizontal, DesignTokens.Spacing.md)
                    .padding(.top, DesignTokens.Spacing.xs)
                    .padding(.bottom, DesignTokens.Spacing.xs)

                // Paper Stage resting above the 2.5D mechanical typewriter platen
                paperStage
                    .frame(maxWidth: DesignTokens.Spacing.maxEditorialWidth)
                    .padding(.horizontal, DesignTokens.Spacing.md)
                    .offset(
                        x: viewModel.engine.animationState.carriageShiftX,
                        y: viewModel.engine.animationState.paperInsertionOffsetY
                    )
                    .zIndex(1)

                // 2.5D Layered Mechanical Typewriter Deck
                TypewriterMachineView(
                    theme: viewModel.activeTypewriter,
                    animationState: viewModel.engine.animationState,
                    onCarriageReturnTap: {
                        viewModel.triggerCarriageReturn()
                    },
                    onSwitchKeyboardTap: {
                        viewModel.toggleKeyboardMode()
                    },
                    keyboardMode: viewModel.keyboardMode
                )
                .frame(maxWidth: DesignTokens.Spacing.maxEditorialWidth + 24)
                .zIndex(2)
            }
        }
        .sheet(isPresented: $showingSettingsSheet) {
            EditorSettingsSheet(viewModel: viewModel)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingPagesSheet) {
            SavedPagesSheet(
                viewModel: viewModel,
                reduceMotion: reduceMotion
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingExportSheet) {
            ExportPreviewSheet(viewModel: viewModel)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .inactive || newPhase == .background {
                viewModel.flushAutoSaveNow()
            }
        }
        .onAppear {
            viewModel.engine.triggerPaperLoad(reduceMotion: reduceMotion)
        }
    }

    // MARK: - Top Minimal Desk Bar

    private var topEditorialBar: some View {
        HStack(spacing: DesignTokens.Spacing.sm) {
            Button {
                viewModel.reloadSavedDocuments()
                showingPagesSheet = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "doc.on.doc")
                        .font(.system(size: 14, weight: .medium))
                    Text("editor.action.pages")
                        .font(DesignTokens.Typography.uiCaption)
                }
                .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    Capsule()
                        .fill(DesignTokens.Colors.surfaceElevated)
                        .overlay(
                            Capsule()
                                .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.8)
                        )
                )
            }
            .buttonStyle(.plain)
            .frame(minHeight: 44)

            Spacer()

            // Subtle auto-save status indicator
            autoSaveBadge

            Spacer()

            HStack(spacing: 6) {
                Button {
                    showingSettingsSheet = true
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                        .frame(width: 40, height: 40)
                        .background(
                            Circle()
                                .fill(DesignTokens.Colors.surfaceElevated)
                                .overlay(
                                    Circle()
                                        .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.8)
                                )
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("editor.action.customize"))

                Button {
                    viewModel.textController.dismissKeyboard()
                    viewModel.preparePNGExport()
                    showingExportSheet = true
                } label: {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(DesignTokens.Colors.paperIvory)
                        .frame(width: 40, height: 40)
                        .background(
                            Circle()
                                .fill(DesignTokens.Colors.warmBrown)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("editor.action.export"))
            }
        }
    }

    private var autoSaveBadge: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(statusDotColor)
                .frame(width: 6, height: 6)

            Group {
                switch viewModel.autoSaveState {
                case .saving:
                    Text("editor.status.saving")
                case .failed:
                    Text("editor.status.error")
                case .idle, .saved:
                    Text("editor.status.saved")
                }
            }
            .font(DesignTokens.Typography.monoCaption)
            .foregroundStyle(DesignTokens.Colors.secondaryText)

            if viewModel.realisticModeEnabled {
                Text("•")
                    .foregroundStyle(DesignTokens.Colors.mutedMetaText)
                Image(systemName: "lock.fill")
                    .font(.system(size: 9))
                    .foregroundStyle(DesignTokens.Colors.vintageBurgundy)
            }
        }
    }

    private var statusDotColor: Color {
        switch viewModel.autoSaveState {
        case .saving:
            return DesignTokens.Colors.warmBrown
        case .failed:
            return DesignTokens.Colors.destructiveRust
        case .idle, .saved:
            return DesignTokens.Colors.sageAccent
        }
    }

    // MARK: - Paper Stage

    private var paperStage: some View {
        let lineHeight = FontSchemeResolver.lineHeightStep(for: viewModel.activeFont)

        return ZStack(alignment: .topLeading) {
            PaperSurfaceView(
                paper: viewModel.activePaper,
                lineHeight: lineHeight,
                topInset: 72,
                leftMarginX: 26
            )

            VStack(spacing: 0) {
                // Editorial header: date stamp + optional title
                HStack(alignment: .firstTextBaseline) {
                    TextField(
                        String(localized: "editor.title.placeholder"),
                        text: Binding(
                            get: { viewModel.titleText },
                            set: { viewModel.onTitleChanged($0) }
                        )
                    )
                    .font(DesignTokens.Typography.editorialSubhead)
                    .foregroundStyle(Color(hex: viewModel.activeInk.hexColor))
                    .tint(Color(hex: viewModel.activeInk.hexColor))

                    Spacer(minLength: 8)

                    Text(formattedDocumentDate)
                        .font(DesignTokens.Typography.monoCaption)
                        .tracking(1.0)
                        .foregroundStyle(Color(hex: viewModel.activeInk.hexColor).opacity(0.55))
                }
                .padding(.horizontal, 26)
                .padding(.top, 20)
                .padding(.bottom, 10)

                Rectangle()
                    .fill(Color(hex: viewModel.activePaper.ruleColorHex).opacity(0.75))
                    .frame(height: 0.7)
                    .padding(.horizontal, 26)

                // Authoritative UITextView + Deterministic Ink Overlay
                ZStack(alignment: .topLeading) {
                    if viewModel.bodyText.isEmpty {
                        Text("editor.placeholder")
                            .font(.custom(viewModel.activeFont.primaryLatinPostScriptName, size: CGFloat(viewModel.activeFont.defaultPointSize)))
                            .foregroundStyle(Color(hex: viewModel.activeInk.hexColor).opacity(0.32))
                            .padding(.horizontal, 26)
                            .padding(.top, 26)
                            .allowsHitTesting(false)
                    }

                    TypewriterTextView(
                        text: Binding(
                            get: { viewModel.bodyText },
                            set: { viewModel.onBodyTextChanged($0) }
                        ),
                        renderSeed: viewModel.currentDocument.unsignedRenderSeed,
                        typewriterTheme: viewModel.activeTypewriter,
                        inkTheme: viewModel.activeInk,
                        fontScheme: viewModel.activeFont,
                        keyboardMode: viewModel.keyboardMode,
                        realisticModeEnabled: viewModel.realisticModeEnabled,
                        controller: viewModel.textController,
                        onInputEvents: { events in
                            viewModel.handleInputEvents(events, reduceMotion: reduceMotion)
                        },
                        onRequestSystemKeyboard: {
                            viewModel.switchToSystemKeyboard()
                        }
                    )
                }
            }
        }
        .clipShape(
            UnevenRoundedRectangle(
                topLeadingRadius: DesignTokens.Radii.paper,
                bottomLeadingRadius: 0,
                bottomTrailingRadius: 0,
                topTrailingRadius: DesignTokens.Radii.paper
            )
        )
        .overlay(
            UnevenRoundedRectangle(
                topLeadingRadius: DesignTokens.Radii.paper,
                bottomLeadingRadius: 0,
                bottomTrailingRadius: 0,
                topTrailingRadius: DesignTokens.Radii.paper
            )
            .stroke(DesignTokens.Colors.hairlineDivider.opacity(0.65), lineWidth: 0.6)
        )
        .analogPaperShadow()
    }

    private var formattedDocumentDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM dd, yyyy"
        return formatter.string(from: viewModel.currentDocument.documentDate).uppercased()
    }
}
