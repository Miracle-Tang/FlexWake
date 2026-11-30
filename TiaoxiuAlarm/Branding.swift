import SwiftUI

struct WakePalette {
    let dark: Bool

    static let ink = Color(hex: 0x171D32)
    static let peach = Color(hex: 0xFFC39E)
    static let lavender = Color(hex: 0xD8D3FF)
    static let mutedLavender = Color(hex: 0xC4C4DB)

    var background: Color { Color(hex: dark ? 0x141725 : 0xF7F5F1) }
    var surface: Color { Color(hex: dark ? 0x202437 : 0xFFFDF9) }
    var raised: Color { Color(hex: dark ? 0x292D45 : 0xEFEBE5) }
    var line: Color { Color(hex: dark ? 0x35384E : 0xE5DED7) }
    var text: Color { dark ? Color(hex: 0xF5F0EA) : Self.ink }
    var muted: Color { Color(hex: dark ? 0xB6B5CA : 0x666572) }
    var accent: Color { Color(hex: dark ? 0xD1C8FF : 0x514090) }
    var accentSoft: Color { Color(hex: dark ? 0x383255 : 0xECE7FA) }
    var positive: Color { Color(hex: dark ? 0xABE2CE : 0x276653) }
    var positiveSoft: Color { Color(hex: dark ? 0x233B39 : 0xE3F0E9) }
    var rest: Color { Color(hex: dark ? 0xFFC7B0 : 0x934735) }
    var restSoft: Color { Color(hex: dark ? 0x4B3235 : 0xFAE8DF) }

    func color(for kind: CustomDateKind) -> Color { kind == .holiday ? rest : positive }
    func fill(for kind: CustomDateKind) -> Color { kind == .holiday ? restSoft : positiveSoft }
}

extension Color {
    fileprivate init(hex: UInt32) {
        self.init(red: Double(hex >> 16) / 255, green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255)
    }
}

private struct WakePaletteKey: EnvironmentKey {
    static let defaultValue = WakePalette(dark: false)
}

extension EnvironmentValues {
    var wake: WakePalette {
        get { self[WakePaletteKey.self] }
        set { self[WakePaletteKey.self] = newValue }
    }
}

private struct WakeCardModifier: ViewModifier {
    @Environment(\.wake) private var palette
    var padding: CGFloat

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 24)
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.surface, in: shape)
            .overlay { shape.strokeBorder(palette.line, lineWidth: 1).allowsHitTesting(false) }
    }
}

extension View {
    func wakeCard(padding: CGFloat = 16) -> some View {
        modifier(WakeCardModifier(padding: padding))
    }
}

struct WakePage<Content: View>: View {
    @Environment(\.wake) private var palette
    private let content: Content

    init(@ViewBuilder content: () -> Content) { self.content = content() }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                content
            }
            .frame(maxWidth: 580)
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 24)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(palette.background.ignoresSafeArea())
        .foregroundStyle(palette.text)
    }
}

struct WakeHeader<Trailing: View>: View {
    @Environment(\.wake) private var palette
    let title: String
    let subtitle: String
    @ViewBuilder let trailing: () -> Trailing

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(palette.muted)
                Text(title)
                    .font(.largeTitle.bold())
                    .accessibilityAddTraits(.isHeader)
            }
            Spacer(minLength: 0)
            trailing()
        }
    }
}

struct SectionHeading: View {
    @Environment(\.wake) private var palette
    let title: String
    var detail: String? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title).font(.headline).accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            if let detail {
                Text(detail).font(.footnote).foregroundStyle(palette.muted)
            }
        }
    }
}

struct WakeIcon: View {
    let systemName: String
    let foreground: Color
    let background: Color
    var size: CGFloat = 42

    var body: some View {
        Image(systemName: systemName)
            .font(.body.weight(.semibold))
            .foregroundStyle(foreground)
            .frame(width: size, height: size)
            .background(background, in: RoundedRectangle(cornerRadius: 14))
            .accessibilityHidden(true)
    }
}

struct WakePrimaryStyle: ButtonStyle {
    @Environment(\.wake) private var palette
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(palette.dark ? WakePalette.ink : .white)
            .frame(maxWidth: .infinity, minHeight: 52)
            .padding(.horizontal, 12)
            .background(palette.accent, in: RoundedRectangle(cornerRadius: 17))
            .opacity(isEnabled ? (configuration.isPressed ? 0.78 : 1) : 0.42)
    }
}

struct SunHorizon: View {
    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width * 0.72, y: size.height * 0.67)
            let radius = min(size.width * 0.25, size.height * 0.30)
            for multiple in [1.4, 1.85, 2.35, 2.9] {
                let r = radius * multiple
                context.stroke(Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)),
                               with: .color(WakePalette.lavender.opacity(0.17)), lineWidth: 0.75)
            }
            let sun = Path { path in
                path.addArc(center: center, radius: radius, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
                path.closeSubpath()
            }
            context.fill(sun, with: .linearGradient(
                Gradient(colors: [WakePalette.peach, WakePalette.lavender]),
                startPoint: CGPoint(x: center.x, y: center.y - radius), endPoint: center
            ))
            for index in 0..<6 {
                let y = center.y + CGFloat(index) * 6
                let inset = CGFloat(index) * 4
                let line = Path { path in
                    path.move(to: CGPoint(x: center.x - radius + inset, y: y))
                    path.addLine(to: CGPoint(x: center.x + radius - inset, y: y))
                }
                context.stroke(line, with: .color(WakePalette.peach.opacity(0.80 - Double(index) * 0.11)), lineWidth: 1)
            }
            let star = Path { path in
                let x = center.x + radius * 0.92
                let y = center.y - radius * 1.35
                path.move(to: CGPoint(x: x - 4, y: y))
                path.addLine(to: CGPoint(x: x + 4, y: y))
                path.move(to: CGPoint(x: x, y: y - 4))
                path.addLine(to: CGPoint(x: x, y: y + 4))
            }
            context.stroke(star, with: .color(WakePalette.lavender), lineWidth: 1)
        }
        .accessibilityHidden(true)
    }
}

struct WakeIconButton: View {
    let title: String
    let systemName: String
    let foreground: Color
    let background: Color
    var size: CGFloat = 44
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemName)
                .labelStyle(.iconOnly)
                .font(.body.weight(.semibold))
                .foregroundStyle(foreground)
                .frame(width: size, height: size)
                .background(background, in: RoundedRectangle(cornerRadius: size > 44 ? 17 : 13))
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
