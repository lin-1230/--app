import SwiftUI

/// A reusable glass-morphism container view
struct GlassMorphismView<Content: View>: View {
    let content: Content
    var cornerRadius: CGFloat = 20
    var padding: CGFloat = 16
    var intensity: GlassIntensity = .medium

    enum GlassIntensity {
        case light, medium, heavy

        var backgroundOpacity: Double {
            switch self {
            case .light: return 0.06
            case .medium: return 0.10
            case .heavy: return 0.16
            }
        }

        var borderOpacity: Double {
            switch self {
            case .light: return 0.08
            case .medium: return 0.12
            case .heavy: return 0.18
            }
        }
    }

    init(
        cornerRadius: CGFloat = 20,
        padding: CGFloat = 16,
        intensity: GlassIntensity = .medium,
        @ViewBuilder content: () -> Content
    ) {
        self.cornerRadius = cornerRadius
        self.padding = padding
        self.intensity = intensity
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(.ultraThinMaterial)
                    .opacity(intensity.backgroundOpacity)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(intensity.borderOpacity),
                                Color.white.opacity(intensity.borderOpacity * 0.3)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
    }
}

/// Glass button style
struct GlassButtonStyle: ButtonStyle {
    var tint: Color = AppTheme.accentColor

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(tint.opacity(configuration.isPressed ? 0.6 : 0.8))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.white.opacity(0.2), lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

#Preview {
    ZStack {
        GradientBackground()
        GlassMorphismView {
            VStack(spacing: 16) {
                Text("Glass Container")
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)
                Text("This is a glass morphism test")
                    .font(.body)
                    .foregroundColor(AppTheme.textSecondary)
                Button("Glass Button") {}
                    .buttonStyle(GlassButtonStyle())
            }
        }
        .padding(32)
    }
}
