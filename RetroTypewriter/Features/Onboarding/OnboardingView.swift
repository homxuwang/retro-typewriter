import SwiftUI

/// Concise 3-step vintage onboarding with interactive mechanical test keys,
/// paper/ink selection, and local-first privacy commitment. Skippable anytime.
struct OnboardingView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let environment: AppEnvironment
    let onFinish: () -> Void

    @State private var stepIndex: Int = 0
    @State private var selectedPaperID: String = "paper_ivory_plain"
    @State private var selectedInkID: String = "ink_classic_black"
    @State private var pressedDemoKey: String?

    private let catalog = ThemeCatalog.shared

    var body: some View {
        ZStack {
            DesignTokens.Colors.deskBackground
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Top Skip Bar
                HStack {
                    Spacer()
                    Button {
                        completeOnboarding()
                    } label: {
                        Text("onboarding.action.skip")
                            .font(DesignTokens.Typography.uiCallout)
                            .foregroundStyle(DesignTokens.Colors.secondaryText)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                    }
                    .frame(minHeight: 44)
                    .accessibilityIdentifier("onboarding.skip")
                }
                .padding(.horizontal, DesignTokens.Spacing.md)

                TabView(selection: $stepIndex) {
                    step1Welcome.tag(0)
                    step2Stationery.tag(1)
                    step3LocalFirst.tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut(duration: 0.25), value: stepIndex)

                // Bottom Progress Dots + Primary CTA
                VStack(spacing: DesignTokens.Spacing.md) {
                    HStack(spacing: 8) {
                        ForEach(0..<3, id: \.self) { index in
                            Capsule()
                                .fill(index == stepIndex ? DesignTokens.Colors.warmBrown : DesignTokens.Colors.hairlineDivider)
                                .frame(width: index == stepIndex ? 22 : 7, height: 7)
                        }
                    }

                    Button {
                        if stepIndex < 2 {
                            stepIndex += 1
                        } else {
                            completeOnboarding()
                        }
                    } label: {
                        Text(LocalizedStringKey(stepIndex < 2 ? "onboarding.action.next" : "onboarding.action.start"))
                            .font(DesignTokens.Typography.uiBody.weight(.medium))
                            .foregroundStyle(DesignTokens.Colors.paperIvory)
                            .frame(maxWidth: 340, minHeight: 52)
                            .background(
                                Capsule()
                                    .fill(DesignTokens.Colors.warmBrown)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("onboarding.primary")
                }
                .padding(.horizontal, DesignTokens.Spacing.lg)
                .padding(.bottom, DesignTokens.Spacing.xl)
            }
        }
    }

    private var step1Welcome: some View {
        VStack(spacing: DesignTokens.Spacing.lg) {
            Spacer()

            // Tactile vintage paper card + 3 interactive mechanical test keys
            VStack(spacing: DesignTokens.Spacing.md) {
                ZStack {
                    PaperSurfaceView(paper: catalog.paper(id: "paper_ivory_plain"), lineHeight: 24, topInset: 24, leftMarginX: 20)
                        .frame(maxWidth: 290, maxHeight: 150)
                        .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radii.paper))
                        .analogPaperShadow()

                    VStack(spacing: 8) {
                        Text("RETRO TYPEWRITER")
                            .font(DesignTokens.Typography.monoCaption)
                            .tracking(2.2)
                            .foregroundStyle(DesignTokens.Colors.secondaryText)
                        Text("onboarding.sample.quote")
                            .font(.custom("CourierPrime-Regular", size: 15))
                            .foregroundStyle(DesignTokens.Colors.inkBlack)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                    }
                }

                // 3 playable mechanical keys so the user feels the craft on first launch
                HStack(spacing: 14) {
                    ForEach(["C", "O", "Z"], id: \.self) { letter in
                        let isDown = pressedDemoKey == letter
                        Button {
                            triggerDemoKey(letter)
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(Color(hex: "#242220"))
                                    .overlay(Circle().stroke(Color(hex: "#C7C1B7"), lineWidth: 2))
                                    .shadow(color: Color.black.opacity(isDown ? 0.12 : 0.35), radius: isDown ? 1 : 3, y: isDown ? 1 : 3)
                                Text(letter)
                                    .font(.system(size: 16, weight: .medium, design: .monospaced))
                                    .foregroundStyle(Color(hex: "#F5EFE3"))
                            }
                            .frame(width: 48, height: 48)
                            .offset(y: isDown && !reduceMotion ? 2.5 : 0)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Text("onboarding.step1.tap_hint")
                    .font(DesignTokens.Typography.monoCaption)
                    .foregroundStyle(DesignTokens.Colors.mutedMetaText)
            }

            VStack(spacing: DesignTokens.Spacing.xs) {
                Text("onboarding.step1.title")
                    .font(DesignTokens.Typography.editorialDisplay)
                    .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                    .multilineTextAlignment(.center)

                Text("onboarding.step1.subtitle")
                    .font(DesignTokens.Typography.uiBody)
                    .foregroundStyle(DesignTokens.Colors.secondaryText)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, DesignTokens.Spacing.lg)
            }

            Spacer()
        }
        .padding(.horizontal, DesignTokens.Spacing.md)
    }

    private var step2Stationery: some View {
        VStack(spacing: DesignTokens.Spacing.lg) {
            Spacer()

            VStack(spacing: DesignTokens.Spacing.xs) {
                Text("onboarding.step2.title")
                    .font(DesignTokens.Typography.editorialTitle)
                    .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                    .multilineTextAlignment(.center)

                Text("onboarding.step2.subtitle")
                    .font(DesignTokens.Typography.uiBody)
                    .foregroundStyle(DesignTokens.Colors.secondaryText)
                    .multilineTextAlignment(.center)
            }

            HStack(spacing: DesignTokens.Spacing.md) {
                ForEach(catalog.papers) { paper in
                    let isSelected = paper.id == selectedPaperID
                    Button {
                        selectedPaperID = paper.id
                        environment.typewriterEngine.hapticEngine.play(.keyStrike)
                    } label: {
                        VStack(spacing: DesignTokens.Spacing.xs) {
                            PaperSurfaceView(paper: paper, lineHeight: 16, topInset: 14, leftMarginX: 14)
                                .frame(height: 112)
                                .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radii.paper))
                                .overlay(
                                    RoundedRectangle(cornerRadius: DesignTokens.Radii.paper)
                                        .stroke(isSelected ? DesignTokens.Colors.warmBrown : DesignTokens.Colors.hairlineDivider, lineWidth: isSelected ? 2 : 0.8)
                                )
                                .analogPaperShadow(lifted: isSelected)

                            Text(LocalizedStringKey(paper.localizedNameKey))
                                .font(DesignTokens.Typography.uiCallout)
                                .foregroundStyle(isSelected ? DesignTokens.Colors.warmBrown : DesignTokens.Colors.secondaryText)
                        }
                    }
                    .buttonStyle(.plain)
                    .frame(maxWidth: 150)
                }
            }

            HStack(spacing: DesignTokens.Spacing.md) {
                ForEach(catalog.inks) { ink in
                    let isSelected = ink.id == selectedInkID
                    Button {
                        selectedInkID = ink.id
                        environment.typewriterEngine.hapticEngine.play(.keyStrike)
                    } label: {
                        Circle()
                            .fill(Color(hex: ink.hexColor))
                            .frame(width: 34, height: 34)
                            .overlay(
                                Circle()
                                    .stroke(DesignTokens.Colors.warmBrown, lineWidth: isSelected ? 2.5 : 0)
                                    .padding(-4)
                            )
                    }
                    .buttonStyle(.plain)
                    .frame(minWidth: 44, minHeight: 44)
                    .accessibilityLabel(Text(LocalizedStringKey(ink.localizedNameKey)))
                }
            }

            Spacer()
        }
        .padding(.horizontal, DesignTokens.Spacing.lg)
    }

    private var step3LocalFirst: some View {
        VStack(spacing: DesignTokens.Spacing.lg) {
            Spacer()

            ZStack {
                Circle()
                    .fill(DesignTokens.Colors.sageAccent.opacity(0.20))
                    .frame(width: 96, height: 96)
                Image(systemName: "lock.doc")
                    .font(.system(size: 38, weight: .light))
                    .foregroundStyle(DesignTokens.Colors.warmBrown)
            }

            VStack(spacing: DesignTokens.Spacing.sm) {
                Text("onboarding.step3.title")
                    .font(DesignTokens.Typography.editorialTitle)
                    .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                    .multilineTextAlignment(.center)

                Text("onboarding.step3.subtitle")
                    .font(DesignTokens.Typography.uiBody)
                    .foregroundStyle(DesignTokens.Colors.secondaryText)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, DesignTokens.Spacing.lg)
            }

            Spacer()
        }
        .padding(.horizontal, DesignTokens.Spacing.md)
    }

    private func triggerDemoKey(_ letter: String) {
        pressedDemoKey = letter
        environment.typewriterEngine.soundEngine.play(.keyStrike)
        environment.typewriterEngine.hapticEngine.play(.keyStrike)
        Task {
            try? await Task.sleep(nanoseconds: 110_000_000)
            if pressedDemoKey == letter {
                pressedDemoKey = nil
            }
        }
    }

    private func completeOnboarding() {
        if let settings = try? environment.documentRepository.fetchOrCreateSettings() {
            settings.defaultPaperID = selectedPaperID
            settings.defaultInkID = selectedInkID
            settings.hasCompletedOnboarding = true
            try? environment.documentRepository.save()
        }
        onFinish()
    }
}
