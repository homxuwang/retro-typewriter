import SwiftUI

// MARK: - Mood & Weather Presentation Metadata

extension MoodType {
    var localizationKey: String {
        "mood.\(rawValue)"
    }

    var haloHex: String {
        switch self {
        case .happy: return "#E8C988"
        case .calm: return "#A9BCA6"
        case .excited: return "#D9A38E"
        case .tired: return "#B7AEBF"
        case .sad: return "#9CB2C4"
        case .anxious: return "#CEAB9E"
        case .grateful: return "#D4A3A8"
        case .ordinary: return "#CFC5B6"
        }
    }

    var haloColor: Color {
        Color(hex: haloHex)
    }
}

extension WeatherType {
    var localizationKey: String {
        "weather.\(rawValue)"
    }
}

// MARK: - Original Hand-Drawn Mood Vector Artwork (Zero System Emoji)

/// Bespoke minimal hand-drawn vintage line art with soft watercolor halo for the 8 moods.
struct MoodArtworkView: View {
    let mood: MoodType
    var size: CGFloat = 28

    private var strokeColor: Color { Color(hex: "#5C4A3D") }

    var body: some View {
        ZStack {
            // Soft off-center watercolor wash behind ink lines
            Circle()
                .fill(mood.haloColor.opacity(0.45))
                .frame(width: size * 0.88, height: size * 0.88)
                .offset(x: size * 0.04, y: size * 0.05)

            Canvas { context, canvasSize in
                let w = canvasSize.width
                let h = canvasSize.height
                let lineWidth = max(1.2, w * 0.058)
                let style = StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round)

                switch mood {
                case .happy:
                    // Gentle hand-drawn smiling face with warm cheek arc
                    let face = Path(ellipseIn: CGRect(x: w * 0.16, y: h * 0.16, width: w * 0.68, height: h * 0.68))
                    context.stroke(face, with: .color(strokeColor), style: style)
                    // Curved happy eyes
                    var leftEye = Path()
                    leftEye.addArc(center: CGPoint(x: w * 0.38, y: h * 0.44), radius: w * 0.055, startAngle: .degrees(200), endAngle: .degrees(340), clockwise: false)
                    var rightEye = Path()
                    rightEye.addArc(center: CGPoint(x: w * 0.62, y: h * 0.44), radius: w * 0.055, startAngle: .degrees(200), endAngle: .degrees(340), clockwise: false)
                    context.stroke(leftEye, with: .color(strokeColor), style: style)
                    context.stroke(rightEye, with: .color(strokeColor), style: style)
                    // Warm smile
                    var smile = Path()
                    smile.addArc(center: CGPoint(x: w * 0.50, y: h * 0.54), radius: w * 0.14, startAngle: .degrees(20), endAngle: .degrees(160), clockwise: false)
                    context.stroke(smile, with: .color(strokeColor), style: style)

                case .calm:
                    // Serene horizon ripples + resting closed-eye arc
                    var wave1 = Path()
                    wave1.move(to: CGPoint(x: w * 0.18, y: h * 0.46))
                    wave1.addCurve(to: CGPoint(x: w * 0.82, y: h * 0.46), control1: CGPoint(x: w * 0.36, y: h * 0.34), control2: CGPoint(x: w * 0.64, y: h * 0.58))
                    var wave2 = Path()
                    wave2.move(to: CGPoint(x: w * 0.24, y: h * 0.64))
                    wave2.addCurve(to: CGPoint(x: w * 0.76, y: h * 0.64), control1: CGPoint(x: w * 0.42, y: h * 0.54), control2: CGPoint(x: w * 0.58, y: h * 0.74))
                    let sun = Path(ellipseIn: CGRect(x: w * 0.42, y: h * 0.22, width: w * 0.16, height: h * 0.16))
                    context.stroke(sun, with: .color(strokeColor), style: style)
                    context.stroke(wave1, with: .color(strokeColor), style: style)
                    context.stroke(wave2, with: .color(strokeColor), style: style)

                case .excited:
                    // Vintage 4-point literary sparkle + small companion star
                    var star = Path()
                    star.move(to: CGPoint(x: w * 0.50, y: h * 0.14))
                    star.addQuadCurve(to: CGPoint(x: w * 0.84, y: h * 0.50), control: CGPoint(x: w * 0.54, y: h * 0.46))
                    star.addQuadCurve(to: CGPoint(x: w * 0.50, y: h * 0.86), control: CGPoint(x: w * 0.54, y: h * 0.54))
                    star.addQuadCurve(to: CGPoint(x: w * 0.16, y: h * 0.50), control: CGPoint(x: w * 0.46, y: h * 0.54))
                    star.addQuadCurve(to: CGPoint(x: w * 0.50, y: h * 0.14), control: CGPoint(x: w * 0.46, y: h * 0.46))
                    context.stroke(star, with: .color(strokeColor), style: style)
                    let dot = Path(ellipseIn: CGRect(x: w * 0.74, y: h * 0.20, width: w * 0.08, height: h * 0.08))
                    context.fill(dot, with: .color(strokeColor))

                case .tired:
                    // Sleepy hand-drawn crescent moon + resting dash
                    var moon = Path()
                    moon.addArc(center: CGPoint(x: w * 0.52, y: h * 0.50), radius: w * 0.30, startAngle: .degrees(35), endAngle: .degrees(305), clockwise: false)
                    moon.addQuadCurve(to: CGPoint(x: w * 0.76, y: h * 0.67), control: CGPoint(x: w * 0.40, y: h * 0.52))
                    context.stroke(moon, with: .color(strokeColor), style: style)
                    var zLine = Path()
                    zLine.move(to: CGPoint(x: w * 0.62, y: h * 0.26))
                    zLine.addLine(to: CGPoint(x: w * 0.76, y: h * 0.26))
                    zLine.addLine(to: CGPoint(x: w * 0.63, y: h * 0.39))
                    zLine.addLine(to: CGPoint(x: w * 0.77, y: h * 0.39))
                    context.stroke(zLine, with: .color(strokeColor), style: StrokeStyle(lineWidth: lineWidth * 0.85, lineCap: .round, lineJoin: .round))

                case .sad:
                    // Delicate teardrop outline with inner highlight stroke
                    var drop = Path()
                    drop.move(to: CGPoint(x: w * 0.50, y: h * 0.16))
                    drop.addCurve(to: CGPoint(x: w * 0.76, y: h * 0.58), control1: CGPoint(x: w * 0.65, y: h * 0.34), control2: CGPoint(x: w * 0.76, y: h * 0.45))
                    drop.addArc(center: CGPoint(x: w * 0.50, y: h * 0.58), radius: w * 0.26, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: false)
                    drop.addCurve(to: CGPoint(x: w * 0.50, y: h * 0.16), control1: CGPoint(x: w * 0.24, y: h * 0.45), control2: CGPoint(x: w * 0.35, y: h * 0.34))
                    context.stroke(drop, with: .color(strokeColor), style: style)
                    var glint = Path()
                    glint.addArc(center: CGPoint(x: w * 0.50, y: h * 0.59), radius: w * 0.14, startAngle: .degrees(110), endAngle: .degrees(165), clockwise: false)
                    context.stroke(glint, with: .color(strokeColor), style: style)

                case .anxious:
                    // Hand-drawn tangled coil / restless spiral
                    var spiral = Path()
                    let center = CGPoint(x: w * 0.50, y: h * 0.50)
                    let steps = 54
                    for i in 0...steps {
                        let t = Double(i) / Double(steps)
                        let angle = t * 4.6 * .pi
                        let radius = CGFloat(t) * w * 0.33
                        let pt = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
                        if i == 0 { spiral.move(to: pt) } else { spiral.addLine(to: pt) }
                    }
                    context.stroke(spiral, with: .color(strokeColor), style: style)

                case .grateful:
                    // Hand-drawn vintage heart with delicate botanical stem
                    var heart = Path()
                    heart.move(to: CGPoint(x: w * 0.50, y: h * 0.78))
                    heart.addCurve(to: CGPoint(x: w * 0.18, y: h * 0.40), control1: CGPoint(x: w * 0.28, y: h * 0.66), control2: CGPoint(x: w * 0.18, y: h * 0.52))
                    heart.addCurve(to: CGPoint(x: w * 0.50, y: h * 0.34), control1: CGPoint(x: w * 0.18, y: h * 0.22), control2: CGPoint(x: w * 0.42, y: h * 0.20))
                    heart.addCurve(to: CGPoint(x: w * 0.82, y: h * 0.40), control1: CGPoint(x: w * 0.58, y: h * 0.20), control2: CGPoint(x: w * 0.82, y: h * 0.22))
                    heart.addCurve(to: CGPoint(x: w * 0.50, y: h * 0.78), control1: CGPoint(x: w * 0.82, y: h * 0.52), control2: CGPoint(x: w * 0.72, y: h * 0.66))
                    context.stroke(heart, with: .color(strokeColor), style: style)

                case .ordinary:
                    // Balanced minimalist botanical leaf silhouette
                    var leaf = Path()
                    leaf.move(to: CGPoint(x: w * 0.24, y: h * 0.76))
                    leaf.addQuadCurve(to: CGPoint(x: w * 0.78, y: h * 0.22), control: CGPoint(x: w * 0.24, y: h * 0.24))
                    leaf.addQuadCurve(to: CGPoint(x: w * 0.24, y: h * 0.76), control: CGPoint(x: w * 0.76, y: h * 0.74))
                    context.stroke(leaf, with: .color(strokeColor), style: style)
                    var vein = Path()
                    vein.move(to: CGPoint(x: w * 0.24, y: h * 0.76))
                    vein.addLine(to: CGPoint(x: w * 0.66, y: h * 0.34))
                    context.stroke(vein, with: .color(strokeColor), style: StrokeStyle(lineWidth: lineWidth * 0.8, lineCap: .round))
                }
            }
            .frame(width: size, height: size)
        }
        .frame(width: size, height: size)
        .accessibilityLabel(Text(LocalizedStringKey(mood.localizationKey)))
    }
}

// MARK: - Original Hand-Drawn Weather Vector Artwork

struct WeatherArtworkView: View {
    let weather: WeatherType
    var size: CGFloat = 22
    var tint: Color = Color(hex: "#5C4A3D")

    var body: some View {
        Canvas { context, canvasSize in
            let w = canvasSize.width
            let h = canvasSize.height
            let lw = max(1.2, w * 0.068)
            let style = StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round)

            switch weather {
            case .sunny:
                let sun = Path(ellipseIn: CGRect(x: w * 0.31, y: h * 0.31, width: w * 0.38, height: h * 0.38))
                context.stroke(sun, with: .color(tint), style: style)
                for i in 0..<8 {
                    let angle = Double(i) * (.pi / 4.0)
                    let inner = w * 0.28
                    let outer = w * 0.40
                    var ray = Path()
                    ray.move(to: CGPoint(x: w * 0.5 + cos(angle) * inner, y: h * 0.5 + sin(angle) * inner))
                    ray.addLine(to: CGPoint(x: w * 0.5 + cos(angle) * outer, y: h * 0.5 + sin(angle) * outer))
                    context.stroke(ray, with: .color(tint), style: style)
                }

            case .cloudy:
                let cloud = cloudPath(in: canvasSize, yOffset: h * 0.14)
                context.stroke(cloud, with: .color(tint), style: style)

            case .rainy:
                let cloud = cloudPath(in: canvasSize, yOffset: 0)
                context.stroke(cloud, with: .color(tint), style: style)
                for xFrac in [0.34, 0.52, 0.68] {
                    var drop = Path()
                    drop.move(to: CGPoint(x: w * xFrac, y: h * 0.68))
                    drop.addLine(to: CGPoint(x: w * (xFrac - 0.06), y: h * 0.86))
                    context.stroke(drop, with: .color(tint), style: style)
                }

            case .snowy:
                let cloud = cloudPath(in: canvasSize, yOffset: 0)
                context.stroke(cloud, with: .color(tint), style: style)
                for (xFrac, yFrac) in [(0.34, 0.78), (0.52, 0.84), (0.68, 0.76)] {
                    let dot = Path(ellipseIn: CGRect(x: w * xFrac - 1.5, y: h * yFrac - 1.5, width: 3, height: 3))
                    context.fill(dot, with: .color(tint))
                }

            case .windy:
                var gust1 = Path()
                gust1.move(to: CGPoint(x: w * 0.14, y: h * 0.42))
                gust1.addLine(to: CGPoint(x: w * 0.72, y: h * 0.42))
                gust1.addArc(center: CGPoint(x: w * 0.72, y: h * 0.30), radius: w * 0.12, startAngle: .degrees(90), endAngle: .degrees(-90), clockwise: true)
                var gust2 = Path()
                gust2.move(to: CGPoint(x: w * 0.22, y: h * 0.64))
                gust2.addLine(to: CGPoint(x: w * 0.64, y: h * 0.64))
                gust2.addArc(center: CGPoint(x: w * 0.64, y: h * 0.74), radius: w * 0.10, startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: false)
                context.stroke(gust1, with: .color(tint), style: style)
                context.stroke(gust2, with: .color(tint), style: style)
            }
        }
        .frame(width: size, height: size)
        .accessibilityLabel(Text(LocalizedStringKey(weather.localizationKey)))
    }

    private func cloudPath(in size: CGSize, yOffset: CGFloat) -> Path {
        let w = size.width
        let h = size.height
        var path = Path()
        path.move(to: CGPoint(x: w * 0.26, y: h * 0.58 + yOffset))
        path.addArc(center: CGPoint(x: w * 0.28, y: h * 0.47 + yOffset), radius: w * 0.11, startAngle: .degrees(90), endAngle: .degrees(250), clockwise: false)
        path.addArc(center: CGPoint(x: w * 0.48, y: h * 0.37 + yOffset), radius: w * 0.16, startAngle: .degrees(200), endAngle: .degrees(350), clockwise: false)
        path.addArc(center: CGPoint(x: w * 0.70, y: h * 0.48 + yOffset), radius: w * 0.10, startAngle: .degrees(270), endAngle: .degrees(90), clockwise: false)
        path.closeSubpath()
        return path
    }
}

// MARK: - Reusable Mood & Weather Badges + Mood Picker Sheet

struct MoodBadgeView: View {
    let mood: MoodType
    var compact: Bool = false

    var body: some View {
        HStack(spacing: 6) {
            MoodArtworkView(mood: mood, size: compact ? 18 : 22)
            if !compact {
                Text(LocalizedStringKey(mood.localizationKey))
                    .font(DesignTokens.Typography.uiCaption)
                    .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
            }
        }
        .padding(.horizontal, compact ? 6 : 10)
        .padding(.vertical, compact ? 4 : 5)
        .background(
            Capsule()
                .fill(mood.haloColor.opacity(0.24))
                .overlay(
                    Capsule()
                        .stroke(mood.haloColor.opacity(0.60), lineWidth: 0.8)
                )
        )
    }
}

struct WeatherBadgeView: View {
    let weather: WeatherType
    var compact: Bool = false

    var body: some View {
        HStack(spacing: 5) {
            WeatherArtworkView(weather: weather, size: compact ? 16 : 18, tint: DesignTokens.Colors.warmBrown)
            if !compact {
                Text(LocalizedStringKey(weather.localizationKey))
                    .font(DesignTokens.Typography.uiCaption)
                    .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
            }
        }
        .padding(.horizontal, compact ? 6 : 10)
        .padding(.vertical, compact ? 4 : 5)
        .background(
            Capsule()
                .fill(DesignTokens.Colors.surfaceElevated)
                .overlay(
                    Capsule()
                        .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.8)
                )
        )
    }
}

struct MoodPickerSheet: View {
    @Environment(\.dismiss) private var dismiss

    let selectedMood: MoodType?
    let onSelect: (MoodType?) -> Void

    private let columns = [
        GridItem(.flexible(), spacing: DesignTokens.Spacing.sm),
        GridItem(.flexible(), spacing: DesignTokens.Spacing.sm)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: DesignTokens.Spacing.sm) {
                    ForEach(MoodType.allCases, id: \.self) { mood in
                        let isSelected = mood == selectedMood
                        Button {
                            onSelect(mood)
                            dismiss()
                        } label: {
                            HStack(spacing: DesignTokens.Spacing.sm) {
                                MoodArtworkView(mood: mood, size: 34)
                                Text(LocalizedStringKey(mood.localizationKey))
                                    .font(DesignTokens.Typography.editorialSubhead)
                                    .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, DesignTokens.Spacing.md)
                            .padding(.vertical, DesignTokens.Spacing.sm)
                            .frame(minHeight: 58)
                            .background(
                                RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                                    .fill(isSelected ? mood.haloColor.opacity(0.28) : DesignTokens.Colors.surfaceElevated)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                                            .stroke(
                                                isSelected ? DesignTokens.Colors.warmBrown : DesignTokens.Colors.hairlineDivider,
                                                lineWidth: isSelected ? 1.6 : 0.8
                                            )
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(DesignTokens.Spacing.md)

                if selectedMood != nil {
                    Button {
                        onSelect(nil)
                        dismiss()
                    } label: {
                        Text("mood.action.clear")
                            .font(DesignTokens.Typography.uiCaption)
                            .foregroundStyle(DesignTokens.Colors.secondaryText)
                            .padding(.vertical, DesignTokens.Spacing.xs)
                    }
                    .frame(minHeight: 44)
                }
            }
            .background(DesignTokens.Colors.deskBackground)
            .navigationTitle(Text("mood.picker.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(String(localized: "editor.action.done")) {
                        dismiss()
                    }
                    .foregroundStyle(DesignTokens.Colors.warmBrown)
                }
            }
        }
    }
}
