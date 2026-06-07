import SwiftUI

// MARK: - App Theme

enum AppTheme {
    // Primary palette - dreamy purple-blue
    static let accentColor = Color(hex: "#7C6FF7")
    static let accentLight = Color(hex: "#A78BFA")
    static let accentDark = Color(hex: "#5B4FCF")

    // Background
    static let backgroundDark = Color(hex: "#0B0B1A")
    static let backgroundMid = Color(hex: "#13132B")
    static let backgroundLight = Color(hex: "#1A1A3E")

    // Card
    static let cardBackground = Color.white.opacity(0.08)
    static let cardBorder = Color.white.opacity(0.12)

    // Text
    static let textPrimary = Color.white.opacity(0.95)
    static let textSecondary = Color.white.opacity(0.65)
    static let textTertiary = Color.white.opacity(0.40)

    // Emotion colors
    static let emotionJoy = Color(hex: "#FFD700")
    static let emotionFear = Color(hex: "#6B4C85")
    static let emotionSadness = Color(hex: "#5B7DB1")
    static let emotionAnger = Color(hex: "#E74C3C")
    static let emotionSurprise = Color(hex: "#00CED1")
    static let emotionCalm = Color(hex: "#7EC8A0")
    static let emotionConfusion = Color(hex: "#B8A9C9")
    static let emotionLove = Color(hex: "#FF6B8A")

    // Gradients
    static let mainGradient = LinearGradient(
        colors: [
            Color(hex: "#0B0B1A"),
            Color(hex: "#13132B"),
            Color(hex: "#1A1040")
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let accentGradient = LinearGradient(
        colors: [
            Color(hex: "#7C6FF7"),
            Color(hex: "#A78BFA")
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let cardGradient = LinearGradient(
        colors: [
            Color.white.opacity(0.10),
            Color.white.opacity(0.04)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let glowGradient = RadialGradient(
        colors: [
            Color(hex: "#7C6FF7").opacity(0.15),
            Color.clear
        ],
        center: .center,
        startRadius: 0,
        endRadius: 250
    )

    static func emotionColor(for emotion: String) -> Color {
        switch emotion.lowercased() {
        case "joy", "happiness", "excitement", "elation":
            return emotionJoy
        case "fear", "anxiety", "terror", "dread":
            return emotionFear
        case "sadness", "grief", "melancholy", "sorrow":
            return emotionSadness
        case "anger", "frustration", "rage":
            return emotionAnger
        case "surprise", "awe", "wonder":
            return emotionSurprise
        case "calm", "peace", "serenity", "tranquility":
            return emotionCalm
        case "confusion", "uncertainty", "disorientation":
            return emotionConfusion
        case "love", "affection", "warmth", "tenderness":
            return emotionLove
        default:
            return accentLight
        }
    }
}

// MARK: - Color Hex Initializer

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)

        let a, r, g, b: UInt64
        switch hex.count {
        case 6:
            (a, r, g, b) = (255, (int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = ((int >> 24) & 0xFF, (int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
