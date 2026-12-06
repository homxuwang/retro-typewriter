import SwiftUI

/// Understated, warm editorial StoreKit 2 one-time Pro upgrade sheet.
/// No aggressive timers or dark patterns; clearly states existing user writings remain free forever.
struct ProUpgradeSheet: View {
    @Environment(\.dismiss) private var dismiss

    let entitlementService: EntitlementServiceProtocol
    let hapticEngine: TypewriterHapticEngine

    @State private var feedbackMessage: String?
    @State private var isRestoring: Bool = false

    private var isProUnlocked: Bool {
        entitlementService.status.tier == .pro
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: DesignTokens.Spacing.lg) {
                    // Vintage wax-seal crest header
                    VStack(spacing: DesignTokens.Spacing.sm) {
                        VintageWaxSealView(
                            seal: ThemeCatalog.shared.waxSeal(id: "seal_antique_gold"),
                            size: 68
                        )

                        Text("pro.title")
                            .font(DesignTokens.Typography.editorialDisplay)
                            .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                            .multilineTextAlignment(.center)

                        Text("pro.subtitle")
                            .font(DesignTokens.Typography.uiBody)
                            .foregroundStyle(DesignTokens.Colors.secondaryText)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, DesignTokens.Spacing.md)

                    // Collector Edition features card
                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                        benefitRow(
                            icon: "desktopcomputer",
                            titleKey: "pro.benefit.machines.title",
                            detailKey: "pro.benefit.machines.detail"
                        )
                        Divider().background(DesignTokens.Colors.hairlineDivider)
                        benefitRow(
                            icon: "doc.plaintext",
                            titleKey: "pro.benefit.papers.title",
                            detailKey: "pro.benefit.papers.detail"
                        )
                        Divider().background(DesignTokens.Colors.hairlineDivider)
                        benefitRow(
                            icon: "sparkles",
                            titleKey: "pro.benefit.future.title",
                            detailKey: "pro.benefit.future.detail"
                        )
                        Divider().background(DesignTokens.Colors.hairlineDivider)
                        benefitRow(
                            icon: "heart",
                            titleKey: "pro.benefit.promise.title",
                            detailKey: "pro.benefit.promise.detail"
                        )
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
                    .analogPaperShadow()

                    if let feedbackMessage {
                        Text(feedbackMessage)
                            .font(DesignTokens.Typography.uiCaption)
                            .foregroundStyle(DesignTokens.Colors.warmBrown)
                            .multilineTextAlignment(.center)
                    } else if let error = entitlementService.lastErrorMessage {
                        Text(error)
                            .font(DesignTokens.Typography.uiCaption)
                            .foregroundStyle(DesignTokens.Colors.destructiveRust)
                            .multilineTextAlignment(.center)
                    }

                    // Primary one-time unlock CTA
                    if isProUnlocked {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.seal.fill")
                                .foregroundStyle(DesignTokens.Colors.sageAccent)
                            Text("pro.status.unlocked")
                                .font(DesignTokens.Typography.uiBody.weight(.medium))
                                .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                        }
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(
                            RoundedRectangle(cornerRadius: DesignTokens.Radii.button, style: .continuous)
                                .fill(DesignTokens.Colors.sageAccent.opacity(0.18))
                        )
                    } else {
                        Button {
                            Task {
                                let outcome = await entitlementService.purchasePro()
                                switch outcome {
                                case .purchased:
                                    hapticEngine.play(.completion)
                                    feedbackMessage = String(localized: "pro.status.unlocked")
                                case .pending:
                                    feedbackMessage = String(localized: "pro.status.pending")
                                case .cancelled, .unverified:
                                    break
                                }
                            }
                        } label: {
                            HStack(spacing: 8) {
                                if entitlementService.isPurchasing {
                                    ProgressView().tint(DesignTokens.Colors.paperIvory)
                                } else {
                                    Text(
                                        String(localized: "pro.action.unlock_onetime") + " · " + entitlementService.proProductDisplayPrice
                                    )
                                    .font(DesignTokens.Typography.uiBody.weight(.semibold))
                                }
                            }
                            .foregroundStyle(DesignTokens.Colors.paperIvory)
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .background(
                                RoundedRectangle(cornerRadius: DesignTokens.Radii.button, style: .continuous)
                                    .fill(DesignTokens.Colors.vintageBurgundy)
                            )
                        }
                        .buttonStyle(.plain)
                        .disabled(entitlementService.isPurchasing)
                    }

                    // Restore Purchases
                    Button {
                        Task {
                            isRestoring = true
                            defer { isRestoring = false }
                            do {
                                try await entitlementService.restorePurchases()
                                feedbackMessage = isProUnlocked
                                    ? String(localized: "pro.restore.success")
                                    : String(localized: "pro.restore.none")
                            } catch {
                                feedbackMessage = error.localizedDescription
                            }
                        }
                    } label: {
                        HStack(spacing: 6) {
                            if isRestoring {
                                ProgressView().controlSize(.small)
                            }
                            Text("pro.action.restore")
                                .font(DesignTokens.Typography.uiCaption.weight(.medium))
                                .foregroundStyle(DesignTokens.Colors.warmBrown)
                        }
                        .padding(.vertical, 8)
                    }
                    .buttonStyle(.plain)
                    .disabled(isRestoring)
                }
                .padding(.horizontal, DesignTokens.Spacing.md)
                .padding(.bottom, DesignTokens.Spacing.xl)
                .frame(maxWidth: DesignTokens.Spacing.maxEditorialWidth)
                .frame(maxWidth: .infinity)
            }
            .background(DesignTokens.Colors.deskBackground.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(String(localized: "editor.action.done")) {
                        dismiss()
                    }
                    .foregroundStyle(DesignTokens.Colors.warmBrown)
                }
            }
            .task {
                await entitlementService.loadProducts()
                await entitlementService.refreshEntitlements()
            }
        }
    }

    private func benefitRow(icon: String, titleKey: String, detailKey: String) -> some View {
        HStack(alignment: .top, spacing: DesignTokens.Spacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(DesignTokens.Colors.warmBrown)
                .frame(width: 28, height: 28)
                .background(
                    Circle()
                        .fill(DesignTokens.Colors.warmBrown.opacity(0.12))
                )

            VStack(alignment: .leading, spacing: 3) {
                Text(LocalizedStringKey(titleKey))
                    .font(DesignTokens.Typography.editorialSubhead)
                    .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                Text(LocalizedStringKey(detailKey))
                    .font(DesignTokens.Typography.uiCaption)
                    .foregroundStyle(DesignTokens.Colors.secondaryText)
            }
        }
    }
}
