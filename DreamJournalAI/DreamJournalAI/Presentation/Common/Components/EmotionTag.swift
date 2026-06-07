import SwiftUI

struct EmotionTag: View {
    let emotion: String
    var size: TagSize = .small

    enum TagSize {
        case small, medium

        var fontSize: Font {
            switch self {
            case .small: return .caption2
            case .medium: return .caption
            }
        }

        var padding: EdgeInsets {
            switch self {
            case .small: return EdgeInsets(top: 4, leading: 8, bottom: 4, trailing: 8)
            case .medium: return EdgeInsets(top: 6, leading: 12, bottom: 6, trailing: 12)
            }
        }
    }

    var body: some View {
        Text(emotion.capitalized)
            .font(size.fontSize)
            .foregroundColor(AppTheme.emotionColor(for: emotion))
            .padding(size.padding)
            .background(
                Capsule()
                    .fill(AppTheme.emotionColor(for: emotion).opacity(0.15))
            )
            .overlay(
                Capsule()
                    .stroke(
                        AppTheme.emotionColor(for: emotion).opacity(0.3),
                        lineWidth: 0.5
                    )
            )
    }
}

struct StatusBadge: View {
    let status: AnalysisStatus

    var body: some View {
        HStack(spacing: 4) {
            if status.isInProgress {
                ProgressView()
                    .scaleEffect(0.6)
                    .tint(statusColor)
            } else {
                Image(systemName: status.icon)
                    .font(.caption2)
            }
            Text(status.displayName)
                .font(.caption2)
        }
        .foregroundColor(statusColor)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            Capsule()
                .fill(statusColor.opacity(0.12))
        )
    }

    var statusColor: Color {
        switch status {
        case .completed, .polished, .promptsReady, .analyzed, .transcribed:
            return .green
        case .failed:
            return .red
        default:
            return AppTheme.accentLight
        }
    }
}

#Preview {
    ZStack {
        GradientBackground()
        VStack(spacing: 20) {
            HStack {
                EmotionTag(emotion: "Joy")
                EmotionTag(emotion: "Fear")
                EmotionTag(emotion: "Confusion")
                EmotionTag(emotion: "Love", size: .medium)
            }
            StatusBadge(status: .completed)
            StatusBadge(status: .analyzing)
            StatusBadge(status: .failed)
        }
    }
}
