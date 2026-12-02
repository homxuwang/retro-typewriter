import SwiftUI

/// 2.5D layered mechanical typewriter deck driven purely by `TypewriterThemeManifest`.
/// Separating chassis, platen roller, paper bail, ruler scale, ribbon vibrator, typebar basket,
/// and interactive carriage return lever allows unlimited machine themes without duplicating views.
struct TypewriterMachineView: View {
    let theme: TypewriterThemeManifest
    let animationState: TypewriterAnimationState
    let onCarriageReturnTap: () -> Void
    let onSwitchKeyboardTap: () -> Void
    let keyboardMode: KeyboardMode

    private var chassisPrimary: Color { Color(hex: theme.chassisPrimaryHex) }
    private var chassisSecondary: Color { Color(hex: theme.chassisSecondaryHex) }
    private var chassisHighlight: Color { Color(hex: theme.chassisHighlightHex) }
    private var metalTrim: Color { Color(hex: theme.metalTrimHex) }
    private var platenColor: Color { Color(hex: theme.platenHex) }
    private var accentStripe: Color { Color(hex: theme.accentStripeHex) }

    var body: some View {
        VStack(spacing: 0) {
            platenAndBailAssembly
            chassisBodyDeck
        }
        .accessibilityElement(children: .contain)
    }

    // MARK: - Upper Mechanical Assembly (Platen, Paper Bail, Ruler, Return Lever)

    private var platenAndBailAssembly: some View {
        ZStack(alignment: .bottom) {
            // Left chrome carriage return lever (interactive!)
            HStack {
                Button(action: onCarriageReturnTap) {
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [metalTrim.opacity(0.95), metalTrim.opacity(0.60)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(width: 40, height: 10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .stroke(Color.white.opacity(0.35), lineWidth: 0.7)
                            )

                        Circle()
                            .fill(metalTrim)
                            .frame(width: 14, height: 14)
                            .offset(x: -2)
                            .shadow(color: DesignTokens.Colors.shadowTint.opacity(0.28), radius: 2, y: 1)
                    }
                    .padding(.vertical, 10)
                    .padding(.horizontal, 6)
                }
                .buttonStyle(.plain)
                .rotationEffect(.degrees(animationState.returnLeverAngle), anchor: .trailing)
                .accessibilityLabel(Text("a11y.return_lever"))
                .frame(minWidth: 44, minHeight: 44)

                Spacer()

                // Right platen chrome knob + margin bell indicator
                HStack(spacing: 6) {
                    Circle()
                        .fill(accentStripe)
                        .frame(width: 7, height: 7)
                        .opacity(0.25 + animationState.bellPulseOpacity * 0.75)
                        .shadow(color: accentStripe.opacity(animationState.bellPulseOpacity * 0.8), radius: 5)

                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [platenColor.opacity(0.9), chassisHighlight, platenColor],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(width: 14, height: 26)
                        .overlay(
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .stroke(metalTrim.opacity(0.45), lineWidth: 0.7)
                        )
                }
                .padding(.trailing, 8)
            }
            .zIndex(4)

            // Main vulcanized rubber platen roller
            HStack(spacing: 0) {
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(metalTrim.opacity(0.85))
                    .frame(width: 10, height: 22)

                ZStack {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    platenColor.opacity(0.82),
                                    platenColor.opacity(0.98),
                                    chassisHighlight.opacity(0.55),
                                    platenColor
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )

                    // Subtle rolling grip ridges to convey rotational motion on line feed
                    PlatenRidgesView(phaseDegrees: animationState.platenRotationDegrees)
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                }
                .frame(height: 22)

                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(metalTrim.opacity(0.85))
                    .frame(width: 10, height: 22)
            }
            .padding(.horizontal, 24)
            .offset(x: animationState.carriageShiftX * 0.45)
            .zIndex(1)

            // Chrome paper bail bar + dual pinch rollers (overlays paper edge for 2.5D depth)
            ZStack {
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.85), metalTrim, metalTrim.opacity(0.55)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(height: 3.5)
                    .padding(.horizontal, 36)
                    .shadow(color: Color.black.opacity(0.32), radius: 1.5, y: 1.5)

                HStack {
                    Spacer().frame(width: 66)
                    pinchRoller
                    Spacer()
                    pinchRoller
                    Spacer().frame(width: 66)
                }
            }
            .offset(y: -11)
            .zIndex(3)
        }
        .frame(height: 36)
    }

    private var pinchRoller: some View {
        RoundedRectangle(cornerRadius: 2.5, style: .continuous)
            .fill(platenColor)
            .frame(width: 14, height: 8)
            .overlay(
                RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                    .stroke(metalTrim.opacity(0.6), lineWidth: 0.7)
            )
    }

    // MARK: - Enamel Chassis, Ruler Scale, Ribbon Vibrator & Typebar Strike Slot

    private var chassisBodyDeck: some View {
        ZStack(alignment: .top) {
            // Main baked-enamel chassis housing
            UnevenRoundedRectangle(
                topLeadingRadius: 12,
                bottomLeadingRadius: 0,
                bottomTrailingRadius: 0,
                topTrailingRadius: 12
            )
            .fill(
                LinearGradient(
                    colors: [chassisHighlight.opacity(0.9), chassisPrimary, chassisSecondary],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .overlay(
                UnevenRoundedRectangle(
                    topLeadingRadius: 12,
                    bottomLeadingRadius: 0,
                    bottomTrailingRadius: 0,
                    topTrailingRadius: 12
                )
                .stroke(
                    LinearGradient(
                        colors: [metalTrim.opacity(0.55), Color.clear],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 1
                )
            )
            .shadow(color: DesignTokens.Colors.shadowTint.opacity(0.28), radius: 8, y: -3)

            VStack(spacing: 4) {
                // Precision character ruler scale bar
                rulerScaleBar
                    .padding(.top, 5)
                    .padding(.horizontal, 26)

                // Typebar basket + ribbon vibrator + compact keyboard mode toggle
                HStack(alignment: .center) {
                    // Vintage maker accent pinstripe
                    HStack(spacing: 4) {
                        Capsule()
                            .fill(accentStripe)
                            .frame(width: 18, height: 2.5)
                        Text("NO. 01")
                            .font(DesignTokens.Typography.monoCaption)
                            .tracking(1.4)
                            .foregroundStyle(metalTrim.opacity(0.85))
                    }
                    .padding(.leading, 16)

                    Spacer()

                    // Typebar basket + live animated striking hammer + ribbon fork
                    typebarStrikeWell

                    Spacer()

                    // Seamless 1-tap keyboard toggle (System IME <-> Retro Mechanical EN)
                    Button(action: onSwitchKeyboardTap) {
                        HStack(spacing: 4) {
                            Image(systemName: keyboardMode == .system ? "keyboard" : "globe")
                                .font(.system(size: 12, weight: .medium))
                            Text(keyboardMode == .system ? "MECH" : "SYS")
                                .font(DesignTokens.Typography.monoCaption)
                                .tracking(0.8)
                        }
                        .foregroundStyle(Color(hex: theme.keycapLegendHex))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(
                            Capsule()
                                .fill(Color(hex: theme.keycapFillHex))
                                .overlay(
                                    Capsule()
                                        .stroke(metalTrim.opacity(0.5), lineWidth: 0.9)
                                )
                        )
                    }
                    .buttonStyle(.plain)
                    .frame(minWidth: 44, minHeight: 34)
                    .padding(.trailing, 12)
                    .accessibilityLabel(Text("a11y.switch_keyboard"))
                }
                .padding(.bottom, 6)
            }
        }
        .frame(height: 62)
    }

    private var rulerScaleBar: some View {
        Canvas { context, size in
            let tickColor = metalTrim.opacity(0.55)
            let centerColor = accentStripe.opacity(0.9)
            let spacing: CGFloat = 6
            let count = Int(size.width / spacing)
            let midIndex = count / 2

            for i in 0...count {
                let x = CGFloat(i) * spacing
                let isMajor = i % 5 == 0
                let isCenter = i == midIndex
                let h: CGFloat = isCenter ? 8 : (isMajor ? 6 : 3.5)
                let rect = CGRect(x: x, y: size.height - h, width: isCenter ? 1.5 : 0.9, height: h)
                context.fill(Path(rect), with: .color(isCenter ? centerColor : tickColor))
            }
        }
        .frame(height: 9)
        .drawingGroup()
    }

    private var typebarStrikeWell: some View {
        ZStack(alignment: .bottom) {
            // Recessed typebar basket shadow
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.black.opacity(0.42))
                .frame(width: 96, height: 28)
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(metalTrim.opacity(0.25), lineWidth: 0.7)
                )

            // Static fan of resting steel typebars (cached)
            HStack(spacing: 4) {
                ForEach(0..<9, id: \.self) { index in
                    let angle = Double(index - 4) * 7.0
                    Capsule()
                        .fill(metalTrim.opacity(0.32))
                        .frame(width: 2.2, height: 18)
                        .rotationEffect(.degrees(angle), anchor: .bottom)
                }
            }
            .offset(y: -2)
            .drawingGroup()

            // Dynamic striking steel typebar hammer
            Capsule()
                .fill(
                    LinearGradient(
                        colors: [Color.white, metalTrim],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: 3.4, height: 24)
                .overlay(
                    RoundedRectangle(cornerRadius: 1)
                        .fill(Color.white)
                        .frame(width: 5, height: 4)
                        .offset(y: -11)
                )
                .scaleEffect(y: 0.45 + animationState.typebarStrikeProgress * 0.72, anchor: .bottom)
                .offset(y: -2 - animationState.typebarStrikeProgress * 12)
                .rotationEffect(
                    .degrees(animationState.activeTypebarAngleDegrees * (1.0 - animationState.typebarStrikeProgress)),
                    anchor: .bottom
                )
                .opacity(0.35 + animationState.typebarStrikeProgress * 0.65)

            // Ribbon vibrator metal guide fork + ink ribbon strip
            ZStack {
                Rectangle()
                    .fill(accentStripe.opacity(0.85))
                    .frame(width: 30, height: 3)
                HStack(spacing: 10) {
                    Rectangle().fill(metalTrim).frame(width: 2, height: 10)
                    Rectangle().fill(metalTrim).frame(width: 2, height: 10)
                }
            }
            .offset(y: -14 + animationState.ribbonLiftOffset)
        }
        .frame(width: 96, height: 30)
    }
}

private struct PlatenRidgesView: View {
    let phaseDegrees: Double

    var body: some View {
        Canvas { context, size in
            let normalized = (phaseDegrees.truncatingRemainder(dividingBy: 360)) / 360.0
            let step: CGFloat = 5.5
            let yOffset = CGFloat(normalized) * step

            var y = -step + yOffset
            while y < size.height + step {
                let rect = CGRect(x: 0, y: y, width: size.width, height: 1.1)
                context.fill(Path(rect), with: .color(Color.white.opacity(0.05)))
                y += step
            }
        }
    }
}
