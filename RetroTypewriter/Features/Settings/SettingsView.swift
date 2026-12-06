import SwiftUI
import UIKit

/// Complete Settings screen with warm cream editorial grouping:
/// Typewriter Feel, Writing Atmosphere, Language & Accessibility, Privacy & Storage, and Acknowledgements.
struct SettingsView: View {
    let environment: AppEnvironment
    let router: AppRouter
    let onAppearanceChanged: (AppAppearance) -> Void

    @State private var soundEnabled: Bool = true
    @State private var soundVolume: Double = 0.8
    @State private var hapticsEnabled: Bool = true
    @State private var keyboardMode: KeyboardMode = .system
    @State private var realisticModeEnabled: Bool = false
    @State private var writingPromptsEnabled: Bool = true
    @State private var appearance: AppAppearance = .system
    @State private var selectedTypewriterID: String = "tw_classic_black"
    @State private var cleanupMessage: String?
    @State private var showingProSheet: Bool = false

    private let catalog = ThemeCatalog.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
                typewriterFeelSection
                atmosphereSection
                securityAndSyncSection
                languageAndAccessibilitySection
                privacyAndStorageSection
                aboutSection
            }
            .padding(.horizontal, DesignTokens.Spacing.md)
            .padding(.vertical, DesignTokens.Spacing.md)
            .frame(maxWidth: DesignTokens.Spacing.maxEditorialWidth)
            .frame(maxWidth: .infinity)
        }
        .background(DesignTokens.Colors.deskBackground.ignoresSafeArea())
        .navigationTitle(Text("settings.title"))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingProSheet) {
            ProUpgradeSheet(
                entitlementService: environment.entitlementService,
                hapticEngine: environment.typewriterEngine.hapticEngine
            )
        }
        .onAppear(perform: loadSettings)
    }

    // MARK: - 1. Typewriter Feel

    private var typewriterFeelSection: some View {
        settingsCard(headerKey: "settings.section.feel") {
            Toggle(isOn: $soundEnabled) {
                Text("settings.sound.toggle")
                    .font(DesignTokens.Typography.uiBody)
                    .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
            }
            .tint(DesignTokens.Colors.warmBrown)
            .padding(DesignTokens.Spacing.md)
            .onChange(of: soundEnabled) { _, _ in persistSettings() }

            if soundEnabled {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("settings.sound.volume")
                            .font(DesignTokens.Typography.uiCaption)
                            .foregroundStyle(DesignTokens.Colors.secondaryText)
                        Spacer()
                        Button {
                            let tw = catalog.typewriter(id: selectedTypewriterID)
                            environment.typewriterEngine.soundEngine.playAuditionSequence(
                                pitchShiftCents: Float(tw.pitchShiftCents)
                            )
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "speaker.wave.2")
                                    .font(.system(size: 11))
                                Text("typewriter.picker.audition")
                                    .font(DesignTokens.Typography.monoCaption)
                            }
                            .foregroundStyle(DesignTokens.Colors.warmBrown)
                        }
                        .buttonStyle(.plain)
                    }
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
                Text("settings.keyboard.default")
                    .font(DesignTokens.Typography.uiCaption)
                    .foregroundStyle(DesignTokens.Colors.secondaryText)
                Picker("", selection: $keyboardMode) {
                    Text("editor.keyboard.system").tag(KeyboardMode.system)
                    Text("editor.keyboard.retro").tag(KeyboardMode.retroMechanical)
                }
                .pickerStyle(.segmented)
                .onChange(of: keyboardMode) { _, _ in persistSettings() }
            }
            .padding(DesignTokens.Spacing.md)

            Divider().background(DesignTokens.Colors.hairlineDivider)

            VStack(alignment: .leading, spacing: 4) {
                Toggle(isOn: $realisticModeEnabled) {
                    Text("editor.mode.realistic")
                        .font(DesignTokens.Typography.uiBody)
                        .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                }
                .tint(DesignTokens.Colors.vintageBurgundy)
                .onChange(of: realisticModeEnabled) { _, _ in persistSettings() }

                Text("editor.mode.realistic.hint")
                    .font(DesignTokens.Typography.uiCaption)
                    .foregroundStyle(DesignTokens.Colors.secondaryText)
            }
            .padding(DesignTokens.Spacing.md)
        }
    }

    // MARK: - 2. Writing Atmosphere & Ambient Soundscapes

    private var atmosphereSection: some View {
        let ambient = environment.ambientSoundEngine
        return settingsCard(headerKey: "settings.section.atmosphere") {
            VStack(alignment: .leading, spacing: 10) {
                Text("ambient.section.title")
                    .font(DesignTokens.Typography.uiCaption)
                    .foregroundStyle(DesignTokens.Colors.secondaryText)

                HStack(spacing: 8) {
                    ForEach(AmbientSoundscape.allCases) { scape in
                        let selected = ambient.activeSoundscape == scape
                        Button {
                            ambient.select(scape)
                            environment.typewriterEngine.hapticEngine.play(.keyStrike)
                        } label: {
                            VStack(spacing: 4) {
                                Image(systemName: scape.systemImage)
                                    .font(.system(size: 14))
                                Text(LocalizedStringKey(scape.localizationKey))
                                    .font(DesignTokens.Typography.monoCaption)
                                    .lineLimit(1)
                            }
                            .foregroundStyle(selected ? DesignTokens.Colors.paperIvory : DesignTokens.Colors.inkPrimaryUI)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(selected ? DesignTokens.Colors.warmBrown : DesignTokens.Colors.deskBackground)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }

                if ambient.activeSoundscape != .off {
                    Slider(
                        value: Binding(
                            get: { Double(ambient.volume) },
                            set: { ambient.volume = Float($0) }
                        ),
                        in: 0.05...0.85
                    )
                    .tint(DesignTokens.Colors.sageAccent)
                }
            }
            .padding(DesignTokens.Spacing.md)

            Divider().background(DesignTokens.Colors.hairlineDivider)

            Toggle(isOn: $writingPromptsEnabled) {
                Text("studio.setting.prompts")
                    .font(DesignTokens.Typography.uiBody)
                    .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
            }
            .tint(DesignTokens.Colors.warmBrown)
            .padding(DesignTokens.Spacing.md)
            .onChange(of: writingPromptsEnabled) { _, _ in persistSettings() }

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
    }

    // MARK: - 3. Security (Face ID / Touch ID App Lock) & Optional iCloud Sync

    private var securityAndSyncSection: some View {
        let lockService = environment.appLockService
        let cloudSync = environment.cloudSyncService

        return settingsCard(headerKey: "settings.section.security") {
            VStack(alignment: .leading, spacing: 4) {
                Toggle(
                    isOn: Binding(
                        get: { lockService.isLockEnabled },
                        set: { lockService.setLockEnabled($0) }
                    )
                ) {
                    Label(String(localized: "applock.toggle.title"), systemImage: lockService.biometricSymbolName)
                        .font(DesignTokens.Typography.uiBody)
                        .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                }
                .tint(DesignTokens.Colors.warmBrown)

                Text("applock.toggle.hint")
                    .font(DesignTokens.Typography.uiCaption)
                    .foregroundStyle(DesignTokens.Colors.secondaryText)
            }
            .padding(DesignTokens.Spacing.md)

            Divider().background(DesignTokens.Colors.hairlineDivider)

            VStack(alignment: .leading, spacing: 4) {
                Toggle(
                    isOn: Binding(
                        get: { cloudSync.isSyncOptedIn },
                        set: { cloudSync.isSyncOptedIn = $0 }
                    )
                ) {
                    Label(String(localized: "cloudsync.toggle.title"), systemImage: "icloud")
                        .font(DesignTokens.Typography.uiBody)
                        .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                }
                .tint(DesignTokens.Colors.sageAccent)

                Text(
                    LocalizedStringKey(
                        cloudSync.availability == .readyForCloudKitEntitlement
                            ? "cloudsync.status.ready"
                            : "cloudsync.status.local_only"
                    )
                )
                .font(DesignTokens.Typography.uiCaption)
                .foregroundStyle(DesignTokens.Colors.secondaryText)
            }
            .padding(DesignTokens.Spacing.md)
        }
    }

    // MARK: - 4. Language & Accessibility

    private var languageAndAccessibilitySection: some View {
        settingsCard(headerKey: "settings.section.language") {
            Button {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("settings.language.app")
                            .font(DesignTokens.Typography.uiBody)
                            .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                        Text("settings.language.hint")
                            .font(DesignTokens.Typography.uiCaption)
                            .foregroundStyle(DesignTokens.Colors.secondaryText)
                    }
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(DesignTokens.Colors.warmBrown)
                }
                .padding(DesignTokens.Spacing.md)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Divider().background(DesignTokens.Colors.hairlineDivider)

            HStack(alignment: .top, spacing: DesignTokens.Spacing.sm) {
                Image(systemName: "accessibility")
                    .font(.system(size: 16))
                    .foregroundStyle(DesignTokens.Colors.sageAccent)
                Text("settings.accessibility.note")
                    .font(DesignTokens.Typography.uiCaption)
                    .foregroundStyle(DesignTokens.Colors.secondaryText)
            }
            .padding(DesignTokens.Spacing.md)
        }
    }

    // MARK: - 5. Privacy & Storage

    private var privacyAndStorageSection: some View {
        settingsCard(headerKey: "settings.section.privacy") {
            HStack(alignment: .top, spacing: DesignTokens.Spacing.sm) {
                Image(systemName: "lock.shield")
                    .font(.system(size: 16))
                    .foregroundStyle(DesignTokens.Colors.sageAccent)
                Text("studio.privacy.note")
                    .font(DesignTokens.Typography.uiCaption)
                    .foregroundStyle(DesignTokens.Colors.secondaryText)
            }
            .padding(DesignTokens.Spacing.md)

            Divider().background(DesignTokens.Colors.hairlineDivider)

            VStack(alignment: .leading, spacing: 6) {
                Button {
                    environment.documentRepository.cleanupOrphanedMedia()
                    environment.typewriterEngine.hapticEngine.play(.completion)
                    cleanupMessage = String(localized: "settings.storage.cleaned")
                } label: {
                    HStack {
                        Text("settings.storage.cleanup")
                            .font(DesignTokens.Typography.uiBody)
                            .foregroundStyle(DesignTokens.Colors.warmBrown)
                        Spacer()
                        Image(systemName: "sparkles")
                            .font(.system(size: 13))
                            .foregroundStyle(DesignTokens.Colors.warmBrown)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                if let cleanupMessage {
                    Text(cleanupMessage)
                        .font(DesignTokens.Typography.monoCaption)
                        .foregroundStyle(DesignTokens.Colors.sageAccent)
                }
            }
            .padding(DesignTokens.Spacing.md)
        }
    }

    // MARK: - 6. About, Studio Pro & Open Source Acknowledgements

    private var aboutSection: some View {
        let isPro = environment.entitlementService.status.tier == .pro
        return settingsCard(headerKey: "settings.section.about") {
            Button {
                showingProSheet = true
            } label: {
                HStack {
                    Text("settings.about.edition")
                        .font(DesignTokens.Typography.uiBody)
                        .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                    Spacer()
                    Text(
                        isPro
                            ? String(localized: "pro.status.badge")
                            : "\(String(localized: "pro.action.upgrade_short")) · \(environment.entitlementService.proProductDisplayPrice)"
                    )
                    .font(DesignTokens.Typography.monoCaption)
                    .foregroundStyle(isPro ? DesignTokens.Colors.sageAccent : DesignTokens.Colors.vintageBurgundy)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(DesignTokens.Colors.secondaryText)
                }
                .padding(DesignTokens.Spacing.md)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Divider().background(DesignTokens.Colors.hairlineDivider)

            NavigationLink {
                AcknowledgementsView()
            } label: {
                HStack {
                    Text("settings.about.acknowledgements")
                        .font(DesignTokens.Typography.uiBody)
                        .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(DesignTokens.Colors.secondaryText)
                }
                .padding(DesignTokens.Spacing.md)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("settings.acknowledgements")

            Divider().background(DesignTokens.Colors.hairlineDivider)

            HStack {
                Text("settings.about.version")
                    .font(DesignTokens.Typography.uiBody)
                    .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                Spacer()
                Text(appVersionString)
                    .font(DesignTokens.Typography.monoCaption)
                    .foregroundStyle(DesignTokens.Colors.secondaryText)
            }
            .padding(DesignTokens.Spacing.md)
        }
    }

    private func settingsCard<Content: View>(
        headerKey: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
            Text(LocalizedStringKey(headerKey))
                .font(DesignTokens.Typography.editorialSubhead)
                .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)

            VStack(spacing: 0) {
                content()
            }
            .background(DesignTokens.Colors.surfaceElevated)
            .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                    .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.8)
            )
        }
    }

    private var appVersionString: String {
        let short = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(short) (\(build))"
    }

    private func loadSettings() {
        guard let settings = try? environment.documentRepository.fetchOrCreateSettings() else { return }
        selectedTypewriterID = settings.selectedTypewriterID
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

/// Displays open-source font licenses bundled directly in the app (`SIL OFL 1.1` & `Apache-2.0`).
struct AcknowledgementsView: View {
    private struct LicenseEntry: Identifiable {
        let id: String
        let title: String
        let licenseName: String
        let resourceName: String
    }

    private let entries: [LicenseEntry] = [
        LicenseEntry(
            id: "courier_prime",
            title: "Courier Prime",
            licenseName: "SIL Open Font License 1.1",
            resourceName: "CourierPrime-OFL"
        ),
        LicenseEntry(
            id: "special_elite",
            title: "Special Elite",
            licenseName: "Apache License 2.0",
            resourceName: "SpecialElite-Apache-2.0"
        ),
        LicenseEntry(
            id: "lxgw_wenkai",
            title: "LXGW WenKai Lite (霞鹜文楷)",
            licenseName: "SIL Open Font License 1.1",
            resourceName: "LXGWWenKaiLite-OFL"
        )
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                ForEach(entries) { entry in
                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                        HStack {
                            Text(entry.title)
                                .font(DesignTokens.Typography.editorialSubhead)
                                .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                            Spacer()
                            Text(entry.licenseName)
                                .font(DesignTokens.Typography.monoCaption)
                                .foregroundStyle(DesignTokens.Colors.warmBrown)
                        }

                        Text(loadLicenseText(named: entry.resourceName))
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(DesignTokens.Colors.secondaryText)
                            .lineLimit(18)
                    }
                    .padding(DesignTokens.Spacing.md)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                            .fill(DesignTokens.Colors.surfaceElevated)
                            .overlay(
                                RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                                    .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.8)
                            )
                    )
                }
            }
            .padding(DesignTokens.Spacing.md)
            .frame(maxWidth: DesignTokens.Spacing.maxEditorialWidth)
            .frame(maxWidth: .infinity)
        }
        .background(DesignTokens.Colors.deskBackground.ignoresSafeArea())
        .navigationTitle(Text("settings.about.acknowledgements"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func loadLicenseText(named name: String) -> String {
        let url = Bundle.main.url(forResource: name, withExtension: "txt", subdirectory: "Fonts")
            ?? Bundle.main.url(forResource: name, withExtension: "txt")
        if let url, let text = try? String(contentsOf: url, encoding: .utf8) {
            return text.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return "Licensed for commercial & offline distribution. Full notice archived in Docs/THIRD_PARTY_LICENSES.md."
    }
}
