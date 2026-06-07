import SwiftUI

struct GradientBackground: View {
    var body: some View {
        ZStack {
            // Base dark background
            AppTheme.backgroundDark
                .ignoresSafeArea()

            // Animated gradient orbs
            GeometryReader { geometry in
                ZStack {
                    // Top-right glow
                    Circle()
                        .fill(AppTheme.accentColor.opacity(0.08))
                        .frame(width: 300, height: 300)
                        .blur(radius: 80)
                        .position(x: geometry.size.width * 0.75,
                                  y: geometry.size.height * 0.15)

                    // Bottom-left glow
                    Circle()
                        .fill(Color(hex: "#6B4C85").opacity(0.06))
                        .frame(width: 250, height: 250)
                        .blur(radius: 70)
                        .position(x: geometry.size.width * 0.2,
                                  y: geometry.size.height * 0.8)

                    // Center subtle glow
                    Circle()
                        .fill(AppTheme.accentColor.opacity(0.04))
                        .frame(width: 200, height: 200)
                        .blur(radius: 60)
                        .position(x: geometry.size.width * 0.5,
                                  y: geometry.size.height * 0.5)
                }
            }
            .ignoresSafeArea()
        }
    }
}

struct GradientBackgroundModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(GradientBackground())
    }
}

extension View {
    func dreamBackground() -> some View {
        modifier(GradientBackgroundModifier())
    }
}

#Preview {
    GradientBackground()
}
