import SwiftUI

/// Studio & Preferences screen managing default paper/ink, sound/haptics,
/// keyboard mode, writing prompts visibility, and appearance.
struct StudioRootView: View {
    let environment: AppEnvironment
    let router: AppRouter
    let onAppearanceChanged: (AppAppearance) -> Void

    @State private var defaultPaperID: String = "paper_ivory_plain"
    @State private var defaultInkID: String = "ink_classic_black"
    @State private var soundEnabled: Bool = true
    @State private var soundVolume: Double = 0.8
    @State private var hapticsEnabled: Bool = true
    @State private var keyboardMode: KeyboardMode = .system
    @State private var realisticModeEnabled: Bool = false
    @State private var writingPromptsEnabled: Bool = true
    @State private var appearance: AppAppearance = .system

    private let catalog = ThemeCatalog.shared

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
                    Text("tab.studio")
                        .font(DesignTokens.Typography.editorialDisplay)
                        .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)

                    defaultStationerySection
                    preferencesSection
                    privacyFootnote
                }
                .padding(.horizontal, DesignTokens.Spacing.md)
                .padding(.top, DesignTokens.Spacing.sm)
                .padding(.bottom, DesignTokens.Spacing.xl)
                .frame(maxWidth: DesignTokens.Spacing.maxEditorialWidth)
                .frame(maxWidth: .infinity)
            }
            .background(DesignTokens.Colors.deskBackground.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .onAppear(perform: loadSettings)
        }
    }

    private var defaultStationerySection: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            Text("studio.section.stationery")
                .font(DesignTokens.Typography.editorialSubhead)
                .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)

            HStack(spacing: DesignTokens.Spacing.sm) {
                ForEach(catalog.papers) { paper in
                    let isSelected = paper.id == defaultPaperID
                    Button {
                        defaultPaperID = paper.id
                        persistSettings()
                    } label: {
                        VStack(spacing: 6) {
                            PaperSurfaceView(paper: paper, lineHeight: 14, topInset: 10, leftMarginX: 12)
                                .frame(height: 68)
                                .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radii.paper))
                                .overlay(
                                    RoundedRectangle(cornerRadius: DesignTokens.Radii.paper)
                                        .stroke(isSelected ? DesignTokens.Colors.warmBrown : DesignTokens.Colors.hairlineDivider, lineWidth: isSelected ? 2 : 0.8)
                                )
                                .analogPaperShadow()
                            Text(LocalizedStringKey(paper.localizedNameKey))
                                .font(DesignTokens.Typography.uiCaption)
                                .foregroundStyle(isSelected ? DesignTokens.Colors.warmBrown : DesignTokens.Colors.secondaryText)
                        }
                    }
                    .buttonStyle(.plain)
                    .frame(maxWidth: .infinity)
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: DesignTokens.Spacing.sm) {
                    ForEach(catalog.inks) { ink in
                        let isSelected = ink.id == defaultInkID
                        Button {
                            defaultInkID = ink.id
                            persistSettings()
                        } label: {
                            VStack(spacing: 5) {
                                Circle()
                                    .fill(Color(hex: ink.hexColor))
                                    .frame(width: 32, height: 32)
                                    .overlay(
                                        Circle()
                                            .stroke(isSelected ? DesignTokens.Colors.warmBrown : Color.clear, lineWidth: 2)
                                            .padding(-4)
                                    )
                                Text(LocalizedStringKey(ink.localizedNameKey))
                                    .font(DesignTokens.Typography.monoCaption)
                                    .foregroundStyle(isSelected ? DesignTokens.Colors.inkPrimaryUI : DesignTokens.Colors.secondaryText)
                            }
                            .padding(.vertical, 6)
                            .padding(.horizontal, 8)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var preferencesSection: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            Text("settings.section.experience")
                .font(DesignTokens.Typography.editorialSubhead)
                .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)

            VStack(spacing: 0) {
                Toggle(isOn: $writingPromptsEnabled) {
                    Text("studio.setting.prompts")
                        .font(DesignTokens.Typography.uiBody)
                        .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                }
                .tint(DesignTokens.Colors.warmBrown)
                .padding(DesignTokens.Spacing.md)
                .onChange(of: writingPromptsEnabled) { _, _ in persistSettings() }

                Divider().background(DesignTokens.Colors.hairlineDivider)

                Toggle(isOn: $soundEnabled) {
                    Text("settings.sound.toggle")
                        .font(DesignTokens.Typography.uiBody)
                        .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                }
                .tint(DesignTokens.Colors.warmBrown)
                .padding(DesignTokens.Spacing.md)
                .onChange(of: soundEnabled) { _, _ in persistSettings() }

                if soundEnabled {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("settings.sound.volume")
                            .font(DesignTokens.Typography.uiCaption)
                            .foregroundStyle(DesignTokens.Colors.secondaryText)
                        Slider(value: $soundVolume, in: 0...1)
                            .tint(DesignTokens.Colors.warmBrown)
                            .onChange(of: soundVolume) { _, _ in persistSettings() }
                    }
                    .padding(.horizontal, DesignTokens.Spacing.md)
                    .padding(.bottom, DesignTokens.Spacing.md)
                }

                Divider().background(DesignTokens.Colors.hairlineDivider)

                Toggle(isOn: $hapticsEnabled) {
                    Text("settings.haptics.toggle")
                        .font(DesignTokens.Typography.uiBody)
                        .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                }
                .tint(DesignTokens.Colors.warmBrown)
                .padding(DesignTokens.Spacing.md)
                .onChange(of: hapticsEnabled) { _, _ in persistSettings() }

                Divider().background(DesignTokens.Colors.hairlineDivider)

                VStack(alignment: .leading, spacing: 8) {
                    Text("studio.setting.appearance")
                        .font(DesignTokens.Typography.uiCaption)
                        .foregroundStyle(DesignTokens.Colors.secondaryText)
                    Picker("", selection: $appearance) {
                        Text("studio.appearance.system").tag(AppAppearance.system)
                        Text("studio.appearance.light").tag(AppAppearance.light)
                        Text("studio.appearance.dark").tag(AppAppearance.dark)
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: appearance) { _, newValue in
                        persistSettings()
                        onAppearanceChanged(newValue)
                    }
                }
                .padding(DesignTokens.Spacing.md)
            }
            .background(DesignTokens.Colors.surfaceElevated)
            .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                    .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.8)
            )
        }
    }

    private var privacyFootnote: some View {
        HStack(alignment: .top, spacing: DesignTokens.Spacing.sm) {
            Image(systemName: "lock.shield")
                .font(.system(size: 16))
                .foregroundStyle(DesignTokens.Colors.sageAccent)
            Text("studio.privacy.note")
                .font(DesignTokens.Typography.uiCaption)
                .foregroundStyle(DesignTokens.Colors.secondaryText)
        }
        .padding(DesignTokens.Spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                .fill(DesignTokens.Colors.surfaceElevated.opacity(0.75))
                .overlay(
                    RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                        .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.7)
                )
        )
    }

    private func loadSettings() {
        guard let settings = try? environment.documentRepository.fetchOrCreateSettings() else { return }
        defaultPaperID = settings.defaultPaperID
        defaultInkID = settings.defaultInkID
        soundEnabled = settings.soundEnabled
        soundVolume = settings.soundVolume
        hapticsEnabled = settings.hapticsEnabled
        keyboardMode = settings.keyboardMode
        realisticModeEnabled = settings.realisticModeEnabled
        writingPromptsEnabled = settings.writingPromptsEnabled
        appearance = settings.appearance
    }

    private func persistSettings() {
        guard let settings = try? environment.documentRepository.fetchOrCreateSettings() else { return }
        settings.defaultPaperID = defaultPaperID
        settings.defaultInkID = defaultInkID
        settings.soundEnabled = soundEnabled
        settings.soundVolume = soundVolume
        settings.hapticsEnabled = hapticsEnabled
        settings.keyboardMode = keyboardMode
        settings.realisticModeEnabled = realisticModeEnabled
        settings.writingPromptsEnabled = writingPromptsEnabled
        settings.appearance = appearance
        environment.typewriterEngine.applySettings(settings)
        try? environment.documentRepository.save()
        router.notifyDataChanged()
    }
}
