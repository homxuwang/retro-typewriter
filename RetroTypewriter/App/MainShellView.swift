import SwiftUI

/// Adaptive root shell:
/// - iPhone (Compact): Warm 4-tab bar (Home / Journal / Letters / Studio)
/// - iPad (Regular): NavigationSplitView warm desk sidebar
/// - Full-screen unified `TypewriterEditorView` modal for all writing flows
struct MainShellView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.scenePhase) private var scenePhase

    let environment: AppEnvironment
    @State private var router = AppRouter()
    @State private var showingOnboarding = false
    @State private var appAppearance: AppAppearance = .system

    private var isUITesting: Bool {
        ProcessInfo.processInfo.arguments.contains("--uitesting")
    }

    var body: some View {
        ZStack {
            Group {
                if showingOnboarding {
                    OnboardingView(environment: environment) {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            showingOnboarding = false
                        }
                        router.notifyDataChanged()
                    }
                } else if horizontalSizeClass == .regular {
                    iPadShell
                } else {
                    iPhoneTabShell
                }
            }
            .preferredColorScheme(resolvedColorScheme)
            .fullScreenCover(item: $router.activeEditorSession) { session in
                TypewriterEditorView(
                    viewModel: environment.makeEditorViewModel(for: session.document),
                    environment: environment,
                    router: router,
                    onClose: {
                        router.dismissEditor()
                    }
                )
            }

            if !isUITesting && environment.appLockService.isLocked {
                AppLockOverlayView(
                    lockService: environment.appLockService,
                    hapticEngine: environment.typewriterEngine.hapticEngine
                )
                .transition(.opacity)
                .zIndex(99)
            }
        }
        .onAppear {
            bootstrapState()
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .background {
                environment.ambientSoundEngine.stopPlayback()
                if !isUITesting {
                    environment.appLockService.lockIfEnabled()
                }
            }
        }
    }

    private var iPhoneTabShell: some View {
        TabView(selection: $router.selectedTab) {
            HomeDeskView(
                viewModel: environment.makeHomeDeskViewModel(),
                environment: environment,
                router: router
            )
            .tabItem {
                Label(String(localized: "tab.home"), systemImage: AppTab.home.systemImage)
            }
            .tag(AppTab.home)

            JournalRootView(
                viewModel: environment.makeJournalViewModel(),
                environment: environment,
                router: router
            )
            .tabItem {
                Label(String(localized: "tab.journal"), systemImage: AppTab.journal.systemImage)
            }
            .tag(AppTab.journal)

            CorrespondenceHubView(environment: environment, router: router)
                .tabItem {
                    Label(String(localized: "tab.letters"), systemImage: AppTab.letters.systemImage)
                }
                .tag(AppTab.letters)

            StudioRootView(
                environment: environment,
                router: router,
                onAppearanceChanged: { appAppearance = $0 }
            )
            .tabItem {
                Label(String(localized: "tab.studio"), systemImage: AppTab.studio.systemImage)
            }
            .tag(AppTab.studio)
        }
        .tint(DesignTokens.Colors.warmBrown)
    }

    private var iPadShell: some View {
        NavigationSplitView {
            List(AppTab.allCases, selection: Binding(
                get: { Optional(router.selectedTab) },
                set: { if let tab = $0 { router.selectedTab = tab } }
            )) { tab in
                Label(LocalizedStringKey(tab.localizationKey), systemImage: tab.systemImage)
                    .font(DesignTokens.Typography.editorialSubhead)
                    .tag(tab)
            }
            .navigationTitle(Text("app.name"))
            .scrollContentBackground(.hidden)
            .background(DesignTokens.Colors.deskBackground)
        } detail: {
            switch router.selectedTab {
            case .home:
                HomeDeskView(
                    viewModel: environment.makeHomeDeskViewModel(),
                    environment: environment,
                    router: router
                )
            case .journal:
                JournalRootView(
                    viewModel: environment.makeJournalViewModel(),
                    environment: environment,
                    router: router
                )
            case .letters:
                CorrespondenceHubView(environment: environment, router: router)
            case .studio:
                StudioRootView(
                    environment: environment,
                    router: router,
                    onAppearanceChanged: { appAppearance = $0 }
                )
            }
        }
        .tint(DesignTokens.Colors.warmBrown)
    }

    private var resolvedColorScheme: ColorScheme? {
        switch appAppearance {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    private func bootstrapState() {
        let skipOnboarding = ProcessInfo.processInfo.arguments.contains("--skip-onboarding")
        if let settings = try? environment.documentRepository.fetchOrCreateSettings() {
            appAppearance = settings.appearance
            if skipOnboarding && !settings.hasCompletedOnboarding {
                settings.hasCompletedOnboarding = true
                try? environment.documentRepository.save()
            }
            showingOnboarding = !settings.hasCompletedOnboarding
            environment.typewriterEngine.applySettings(settings)
        }
        // Deferred background cleanup of orphaned media directories (safe >10m age window).
        if !ProcessInfo.processInfo.arguments.contains("--uitesting") {
            Task {
                try? await Task.sleep(nanoseconds: 5_000_000_000)
                environment.documentRepository.cleanupOrphanedMedia()
            }
        }
    }
}
