import SwiftUI

extension Color {
    // Miami dark palette
    static let freqBackground  = Color(hex: "0A0A0F")
    static let freqSurface     = Color(hex: "12121A")
    static let freqCard        = Color(hex: "1A1A28")
    static let freqBorder      = Color(hex: "2A2A3F")
    static let freqPink        = Color(hex: "FF2D78")
    static let freqTurquoise   = Color(hex: "00E5CC")
    static let freqTextMuted   = Color(hex: "8888AA")

    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255
        let g = Double((int >> 8)  & 0xFF) / 255
        let b = Double(int         & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}

// MARK: - Player Colors

private let playerColors: [Color] = [
    .freqPink, .freqTurquoise,
    Color(hex: "FFD60A"), Color(hex: "FF6B35"),
    Color(hex: "A855F7"), Color(hex: "22D3EE"),
    Color(hex: "4ADE80"), Color(hex: "FB923C"),
    Color(hex: "F472B6"), Color(hex: "818CF8"),
    Color(hex: "34D399"), Color(hex: "FCD34D"),
]

func playerColor(for id: String) -> Color {
    let index = abs(id.hashValue) % playerColors.count
    return playerColors[index]
}

// MARK: - View Modifiers

struct FreqCardStyle: ViewModifier {
    var glow: Color? = nil
    func body(content: Content) -> some View {
        content
            .background(Color.freqCard)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(glow ?? Color.freqBorder, lineWidth: glow != nil ? 1.5 : 1)
            )
            .shadow(color: (glow ?? .clear).opacity(0.3), radius: glow != nil ? 12 : 0)
    }
}

extension View {
    func freqCard(glow: Color? = nil) -> some View {
        modifier(FreqCardStyle(glow: glow))
    }
}
