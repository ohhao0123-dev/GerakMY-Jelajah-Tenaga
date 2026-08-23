import SwiftUI

enum GerakTheme {
    static let ink = Color(red: 0.075, green: 0.118, blue: 0.102)
    static let paper = Color(red: 0.957, green: 0.941, blue: 0.902)
    static let cream = Color(red: 1.0, green: 0.992, blue: 0.969)
    static let hibiscus = Color(red: 0.851, green: 0.220, blue: 0.196)
    static let gold = Color(red: 0.945, green: 0.722, blue: 0.176)
    static let forest = Color(red: 0.114, green: 0.416, blue: 0.314)
    static let muted = Color(red: 0.396, green: 0.439, blue: 0.416)
}

struct GerakPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.bold))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .foregroundStyle(.white)
            .background(GerakTheme.hibiscus.opacity(configuration.isPressed ? 0.78 : 1))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

extension View {
    func gerakPanel() -> some View {
        padding(14)
            .background(GerakTheme.cream)
            .foregroundStyle(GerakTheme.ink)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
