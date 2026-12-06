import SwiftUI

/// Horizontal vintage typewriter showcase carousel with live 2.5D chassis preview,
/// distinct acoustic auditioning, and 1-tap machine selection.
struct TypewriterPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let selectedTypewriterID: String
    let soundEngine: TypewriterSoundEngine
    let hapticEngine: TypewriterHapticEngine
    var entitlementService: EntitlementServiceProtocol? = nil
    let onSelect: (TypewriterThemeManifest) -> Void

    @State private var focusedID: String
    @State private var previewAnimState = TypewriterAnimationState()
    @State private var showingProSheet = false

    private let catalog = ThemeCatalog.shared

    init(
        selectedTypewriterID: String,
        soundEngine: TypewriterSoundEngine,
        hapticEngine: TypewriterHapticEngine,
        entitlementService: EntitlementServiceProtocol? = nil,
        onSelect: @escaping (TypewriterThemeManifest) -> Void
    ) {
        self.selectedTypewriterID = selectedTypewriterID
        self.soundEngine = soundEngine
        self.hapticEngine = hapticEngine
        self.entitlementService = entitlementService
        self.onSelect = onSelect
        self._focusedID = State(initialValue: selectedTypewriterID)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: DesignTokens.Spacing.md) {
                TabView(selection: $focusedID) {
                    ForEach(catalog.typewriters) { typewriter in
                        typewriterSlide(typewriter)
                            .tag(typewriter.id)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .always))
                .indexViewStyle(.page(backgroundDisplayMode: .always))
            }
            .background(DesignTokens.Colors.deskBackground.ignoresSafeArea())
            .navigationTitle(Text("typewriter.picker.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(String(localized: "editor.action.done")) {
                        dismiss()
                    }
                    .foregroundStyle(DesignTokens.Colors.warmBrown)
                }
            }
            .sheet(isPresented: $showingProSheet) {
                if let entitlementService {
                    ProUpgradeSheet(entitlementService: entitlementService, hapticEngine: hapticEngine)
                }
            }
        }
    }

    private func typewriterSlide(_ typewriter: TypewriterThemeManifest) -> some View {
        let isCurrent = typewriter.id == selectedTypewriterID
        let isLocked = entitlementService.map { !$0.canUseAsset(typewriter) } ?? false
        let defaultPaper = catalog.paper(id: typewriter.defaultPaperID)
        let defaultInk = catalog.ink(id: typewriter.defaultInkID)

        return ScrollView {
            VStack(spacing: DesignTokens.Spacing.md) {
                // Live mini paper + 2.5D mechanical typewriter showcase
                VStack(spacing: 0) {
                    ZStack(alignment: .topLeading) {
                        PaperSurfaceView(
                            paper: defaultPaper,
                            lineHeight: 16,
                            topInset: 18,
                            leftMarginX: 16
                        )
                        .frame(height: 82)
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
                            .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.7)
                        )

                        VStack(alignment: .leading, spacing: 4) {
                            Text("RETRO TYPEWRITER CO.")
                                .font(DesignTokens.Typography.monoCaption)
                                .tracking(1.3)
                                .foregroundStyle(Color(hex: defaultInk.hexColor).opacity(0.5))
                            Text("The quick brown fox types softly.")
                                .font(.custom("CourierPrime-Regular", size: 13))
                                .foregroundStyle(Color(hex: defaultInk.hexColor))
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 18)
                        .padding(.top, 16)
                    }
                    .padding(.horizontal, 26)
                    .offset(x: previewAnimState.carriageShiftX * 0.5)

                    TypewriterMachineView(
                        theme: typewriter,
                        animationState: previewAnimState,
                        onCarriageReturnTap: {
                            audition(typewriter)
                        },
                        onSwitchKeyboardTap: {
                            audition(typewriter)
                        },
                        keyboardMode: .system
                    )
                    .padding(.horizontal, 8)
                }
                .padding(.top, DesignTokens.Spacing.sm)

                // Editorial specs card
                VStack(spacing: DesignTokens.Spacing.sm) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 6) {
                                Text(LocalizedStringKey(typewriter.localizedNameKey))
                                    .font(DesignTokens.Typography.editorialTitle)
                                    .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)

                                if typewriter.isPro {
                                    Text("PRO")
                                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(DesignTokens.Colors.paperIvory)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Capsule().fill(DesignTokens.Colors.vintageBurgundy))
                                }
                            }

                            Text(LocalizedStringKey(descriptionKey(for: typewriter.id)))
                                .font(DesignTokens.Typography.uiCaption)
                                .foregroundStyle(DesignTokens.Colors.secondaryText)
                        }
                        Spacer()
                        if isCurrent {
                            Text("typewriter.picker.active")
                                .font(DesignTokens.Typography.monoCaption)
                                .foregroundStyle(DesignTokens.Colors.sageAccent)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(
                                    Capsule()
                                        .fill(DesignTokens.Colors.sageAccent.opacity(0.18))
                                )
                        }
                    }

                    Divider().background(DesignTokens.Colors.hairlineDivider)

                    // Tone & recommended pairing row
                    HStack(spacing: DesignTokens.Spacing.md) {
                        specBadge(
                            icon: "waveform",
                            labelKey: acousticToneKey(for: typewriter.id)
                        )
                        specBadge(
                            icon: "keyboard",
                            labelKey: typewriter.keycapStyle == .vintageRoundRing
                                ? "typewriter.spec.round_keys"
                                : "typewriter.spec.cushion_keys"
                        )
                        Spacer()
                        Circle()
                            .fill(Color(hex: defaultInk.hexColor))
                            .frame(width: 14, height: 14)
                            .overlay(Circle().stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.8))
                    }
                }
                .padding(DesignTokens.Spacing.md)
                .background(
                    RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                        .fill(DesignTokens.Colors.surfaceElevated)
                        .overlay(
                            RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                                .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.8)
                        )
                )
                .padding(.horizontal, DesignTokens.Spacing.md)

                // Audition + Use Machine (or Unlock Pro) buttons
                HStack(spacing: DesignTokens.Spacing.sm) {
                    Button {
                        audition(typewriter)
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "speaker.wave.2")
                                .font(.system(size: 14, weight: .medium))
                            Text("typewriter.picker.audition")
                                .font(DesignTokens.Typography.uiCallout.weight(.medium))
                        }
                        .foregroundStyle(DesignTokens.Colors.warmBrown)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(
                            RoundedRectangle(cornerRadius: DesignTokens.Radii.button, style: .continuous)
                                .fill(DesignTokens.Colors.surfaceElevated)
                                .overlay(
                                    RoundedRectangle(cornerRadius: DesignTokens.Radii.button, style: .continuous)
                                        .stroke(DesignTokens.Colors.warmBrown.opacity(0.45), lineWidth: 1)
                                )
                        )
                    }
                    .buttonStyle(.plain)

                    Button {
                        if isLocked {
                            showingProSheet = true
                        } else {
                            hapticEngine.play(.completion)
                            onSelect(typewriter)
                            dismiss()
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: isLocked ? "lock.open" : (isCurrent ? "checkmark" : "desktopcomputer"))
                                .font(.system(size: 14, weight: .medium))
                            Text(LocalizedStringKey(isLocked ? "pro.action.unlock_short" : (isCurrent ? "typewriter.picker.using" : "typewriter.picker.use_this")))
                                .font(DesignTokens.Typography.uiCallout.weight(.medium))
                        }
                        .foregroundStyle(DesignTokens.Colors.paperIvory)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(
                            RoundedRectangle(cornerRadius: DesignTokens.Radii.button, style: .continuous)
                                .fill(isLocked ? DesignTokens.Colors.vintageBurgundy : (isCurrent ? DesignTokens.Colors.sageAccent : DesignTokens.Colors.warmBrown))
                        )
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, DesignTokens.Spacing.md)
                .padding(.bottom, DesignTokens.Spacing.xl)
            }
            .frame(maxWidth: DesignTokens.Spacing.maxEditorialWidth)
            .frame(maxWidth: .infinity)
        }
    }

    private func specBadge(icon: String, labelKey: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 11))
                .foregroundStyle(DesignTokens.Colors.warmBrown)
            Text(LocalizedStringKey(labelKey))
                .font(DesignTokens.Typography.monoCaption)
                .foregroundStyle(DesignTokens.Colors.secondaryText)
        }
    }

    private func audition(_ typewriter: TypewriterThemeManifest) {
        soundEngine.playAuditionSequence(pitchShiftCents: Float(typewriter.pitchShiftCents))
        hapticEngine.play(.keyStrike)
        previewAnimState.triggerKeyStrike(column: 12, character: "A", reduceMotion: reduceMotion)
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 280_000_000)
            previewAnimState.triggerCarriageReturn(reduceMotion: reduceMotion)
        }
    }

    private func descriptionKey(for id: String) -> String {
        switch id {
        case "tw_cream_white": return "theme.typewriter.cream_white.desc"
        case "tw_sage_green": return "theme.typewriter.sage_green.desc"
        case "tw_burgundy_velvet": return "theme.typewriter.burgundy_velvet.desc"
        case "tw_midnight_brass": return "theme.typewriter.midnight_brass.desc"
        default: return "theme.typewriter.classic_black.desc"
        }
    }

    private func acousticToneKey(for id: String) -> String {
        switch id {
        case "tw_cream_white": return "typewriter.tone.crisp"
        case "tw_sage_green": return "typewriter.tone.mellow"
        case "tw_burgundy_velvet": return "typewriter.tone.velvet"
        case "tw_midnight_brass": return "typewriter.tone.deep"
        default: return "typewriter.tone.classic"
        }
    }
}
