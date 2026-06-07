import SwiftUI

struct EmptyStateView: View {
    var icon: String = "moon.zzz.fill"
    var title: String = "还没有梦境"
    var subtitle: String = "记录你的第一个梦\n开启梦境日记之旅"
    var actionTitle: String? = "记录梦境"
    var onAction: (() -> Void)?

    @State private var isAnimating = false

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            // Animated icon
            ZStack {
                Circle()
                    .fill(AppTheme.accentColor.opacity(0.1))
                    .frame(width: 120, height: 120)

                Circle()
                    .fill(AppTheme.accentColor.opacity(0.05))
                    .frame(width: 160, height: 160)

                Image(systemName: icon)
                    .font(.system(size: 48))
                    .foregroundColor(AppTheme.accentLight)
                    .scaleEffect(isAnimating ? 1.0 : 0.8)
                    .opacity(isAnimating ? 1.0 : 0.6)
            }

            VStack(spacing: 8) {
                Text(title)
                    .font(.title3)
                    .fontWeight(.semibold)
                    .foregroundColor(AppTheme.textPrimary)

                Text(subtitle)
                    .font(.body)
                    .foregroundColor(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
            }

            if let actionTitle = actionTitle, let onAction = onAction {
                Button(action: onAction) {
                    HStack(spacing: 8) {
                        Image(systemName: "mic.fill")
                            .font(.caption)
                        Text(actionTitle)
                            .font(.body)
                            .fontWeight(.medium)
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 28)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(AppTheme.accentGradient)
                    )
                }
                .padding(.top, 8)
            }

            Spacer()
        }
        .padding(32)
        .onAppear {
            withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                isAnimating = true
            }
        }
    }
}

#Preview {
    ZStack {
        GradientBackground()
        EmptyStateView(onAction: {})
    }
}
