import SwiftUI

extension Color {
    static let bg          = Color(hex: "191724")
    static let bgSurface   = Color(hex: "1f1d2e")
    static let bgOverlay   = Color(hex: "26233a")
    static let textMuted   = Color(hex: "6e6a86")
    static let textSubtle  = Color(hex: "908caa")
    static let textBase    = Color(hex: "e0def4")
    static let rose        = Color(hex: "ebbcba")
    static let love        = Color(hex: "eb6f92")
    static let gold        = Color(hex: "f6c177")
    static let foam        = Color(hex: "9ccfd8")
    static let iris        = Color(hex: "c4a7e7")

    init(hex: String) {
        let h = hex.trimmingCharacters(in: .init(charactersIn: "#"))
        var rgb: UInt64 = 0
        Scanner(string: h).scanHexInt64(&rgb)
        let r = Double((rgb >> 16) & 0xFF) / 255
        let g = Double((rgb >>  8) & 0xFF) / 255
        let b = Double( rgb        & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}

struct CozyFont {
    static func display(_ size: CGFloat = 28) -> Font { .system(size: size, weight: .semibold, design: .rounded) }
    static func headline(_ size: CGFloat = 17) -> Font { .system(size: size, weight: .semibold, design: .rounded) }
    static func body(_ size: CGFloat = 15) -> Font { .system(size: size, weight: .regular, design: .rounded) }
    static func caption(_ size: CGFloat = 12) -> Font { .system(size: size, weight: .medium, design: .rounded) }
}

struct FrostedCard: ViewModifier {
    var cornerRadius: CGFloat = 20
    func body(content: Content) -> some View {
        content
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous).strokeBorder(Color.white.opacity(0.08), lineWidth: 1))
    }
}

extension View {
    func frostedCard(cornerRadius: CGFloat = 20) -> some View { modifier(FrostedCard(cornerRadius: cornerRadius)) }
    func glowing(color: Color, radius: CGFloat = 16) -> some View {
        self.shadow(color: color, radius: radius / 2).shadow(color: color, radius: radius)
    }
}

extension Zone {
    var accentColor: Color {
        switch self {
        case .bed1: return .iris
        case .bed2: return .rose
        case .desk: return .gold
        case .door: return .foam
        }
    }
    var glowColor: Color {
        switch self {
        case .bed1: return .iris.opacity(0.4)
        case .bed2: return .rose.opacity(0.4)
        case .desk: return .gold.opacity(0.4)
        case .door: return .foam.opacity(0.4)
        }
    }
}
