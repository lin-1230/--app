import SwiftUI

struct LoadingIndicator: View {
    var message: String = "Processing..."
    var showProgress: Bool = true

    var body: some View {
        VStack(spacing: 24) {
            if showProgress {
                ZStack {
                    // Outer ring
                    Circle()
                        .stroke(
                            AppTheme.accentColor.opacity(0.15),
                            lineWidth: 4
                        )
                        .frame(width: 80, height: 80)

                    // Spinning ring
                    Circle()
                        .trim(from: 0, to: 0.7)
                        .stroke(
                            AppTheme.accentGradient,
                            style: StrokeStyle(lineWidth: 4, lineCap: .round)
                        )
                        .frame(width: 80, height: 80)
                        .rotationEffect(.degrees(360))
                        .animation(
                            .linear(duration: 1.5).repeatForever(autoreverses: false),
                            value: UUID()
                        )

                    // Center icon
                    Image(systemName: "moon.stars.fill")
                        .font(.title3)
                        .foregroundColor(AppTheme.accentLight)
                }
            }

            VStack(spacing: 8) {
                Text(message)
                    .font(.body)
                    .foregroundColor(AppTheme.textPrimary)
                    .multilineTextAlignment(.center)

                Text("This may take a moment")
                    .font(.caption)
                    .foregroundColor(AppTheme.textTertiary)
            }
        }
        .padding(32)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(AppTheme.cardBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .stroke(AppTheme.cardBorder, lineWidth: 1)
        )
        .padding(.horizontal, 32)
        .onAppear {
            // Trigger animation
            _ = UUID()
        }
    }
}

struct ShimmerLoadingCard: View {
    @State private var phase: CGFloat = -1

    var body: some View {
        RoundedRectangle(cornerRadius: 20)
            .fill(AppTheme.cardBackground)
            .frame(height: 160)
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.0),
                                Color.white.opacity(0.05),
                                Color.white.opacity(0.0)
                            ],
                            startPoint: UnitPoint(x: phase, y: 0.5),
                            endPoint: UnitPoint(x: phase + 2, y: 0.5)
                        )
                    )
            )
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .onAppear {
                withAnimation(.linear(duration: 1.5).repeatForever(autoreverses: false)) {
                    phase = 1
                }
            }
    }
}

#Preview {
    ZStack {
        GradientBackground()
        VStack(spacing: 20) {
            LoadingIndicator(message: "Analyzing your dream...")
            ShimmerLoadingCard()
                .padding(.horizontal, 32)
        }
    }
}
