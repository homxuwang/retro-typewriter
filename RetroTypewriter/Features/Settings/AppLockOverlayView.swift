import SwiftUI

/// Calm vintage wax-seal privacy curtain presented when Face ID / Touch ID App Lock is active.
struct AppLockOverlayView: View {
    let lockService: AppLockService
    let hapticEngine: TypewriterHapticEngine

    @State private var isAuthenticating: Bool = false

    var body: some View {
        ZStack {
            DesignTokens.Colors.deskBackground
                .ignoresSafeArea()

            VStack(spacing: DesignTokens.Spacing.lg) {
                Spacer()

                VintageWaxSealView(
                    seal: ThemeCatalog.shared.waxSeal(id: "seal_burgundy_rose"),
                    size: 76
                )

                VStack(spacing: 6) {
                    Text("applock.curtain.title")
                        .font(DesignTokens.Typography.editorialDisplay)
                        .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                    Text("applock.curtain.subtitle")
                        .font(DesignTokens.Typography.uiCaption)
                        .foregroundStyle(DesignTokens.Colors.secondaryText)
                        .multilineTextAlignment(.center)
                }

                if let error = lockService.lastAuthError {
                    Text(error)
                        .font(DesignTokens.Typography.monoCaption)
                        .foregroundStyle(DesignTokens.Colors.destructiveRust)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, DesignTokens.Spacing.lg)
                }

                Button {
                    triggerUnlock()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: lockService.biometricSymbolName)
                            .font(.system(size: 16, weight: .medium))
                        Text("applock.action.unlock")
                            .font(DesignTokens.Typography.uiBody.weight(.medium))
                    }
                    .foregroundStyle(DesignTokens.Colors.paperIvory)
                    .frame(maxWidth: 260, minHeight: 50)
                    .background(
                        Capsule()
                            .fill(DesignTokens.Colors.warmBrown)
                    )
                }
                .buttonStyle(.plain)
                .disabled(isAuthenticating)

                Spacer()
            }
            .padding(DesignTokens.Spacing.lg)
        }
        .onAppear {
            triggerUnlock()
        }
    }

    private func triggerUnlock() {
        guard !isAuthenticating else { return }
        isAuthenticating = true
        Task {
            let unlocked = await lockService.unlockWithBiometricsOrPasscode()
            isAuthenticating = false
            if unlocked {
                hapticEngine.play(.completion)
            }
        }
    }
}
