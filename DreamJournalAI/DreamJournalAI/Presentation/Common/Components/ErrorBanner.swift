import SwiftUI

struct ErrorBanner: View {
    let error: ErrorHandler.AppError
    var onDismiss: (() -> Void)?
    var onRetry: (() -> Void)?

    @State private var isVisible = false

    var body: some View {
        HStack(spacing: 12) {
            // Icon
            Image(systemName: error.category.icon)
                .font(.title3)
                .foregroundColor(errorColor)

            // Message
            VStack(alignment: .leading, spacing: 2) {
                Text(errorTitle)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(errorColor)
                Text(error.message)
                    .font(.caption2)
                    .foregroundColor(AppTheme.textSecondary)
                    .lineLimit(2)
            }

            Spacer()

            // Actions
            HStack(spacing: 8) {
                if let onRetry = onRetry {
                    Button(action: onRetry) {
                        Text("Retry")
                            .font(.caption2)
                            .fontWeight(.medium)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(
                                Capsule()
                                    .fill(errorColor.opacity(0.2))
                            )
                    }
                    .buttonStyle(.plain)
                }

                if let onDismiss = onDismiss {
                    Button(action: onDismiss) {
                        Image(systemName: "xmark")
                            .font(.caption2)
                            .foregroundColor(AppTheme.textTertiary)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(errorColor.opacity(0.08))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(errorColor.opacity(0.2), lineWidth: 0.5)
        )
        .offset(y: isVisible ? 0 : -20)
        .opacity(isVisible ? 1 : 0)
        .onAppear {
            withAnimation(.spring(response: 0.4)) {
                isVisible = true
            }
        }
    }

    private var errorTitle: String {
        switch error.category {
        case .network: return "Connection Error"
        case .aiService: return "AI Service Error"
        case .speechRecognition: return "Speech Error"
        case .imageGeneration: return "Image Error"
        case .storage: return "Storage Error"
        case .unknown: return "错误"
        }
    }

    private var errorColor: Color {
        switch error.category {
        case .network: return .orange
        case .aiService: return .purple
        case .speechRecognition: return .blue
        case .imageGeneration: return .pink
        case .storage: return .yellow
        case .unknown: return .red
        }
    }
}

#Preview {
    ZStack {
        GradientBackground()
        VStack(spacing: 16) {
            ErrorBanner(
                error: .init(
                    timestamp: Date(),
                    message: "No internet connection. Please check your network settings.",
                    underlyingError: nil,
                    category: .network
                ),
                onRetry: {}
            )
            ErrorBanner(
                error: .init(
                    timestamp: Date(),
                    message: "Invalid API key. Please check your settings.",
                    underlyingError: nil,
                    category: .aiService
                ),
                onRetry: {}
            )
        }
        .padding()
    }
}
