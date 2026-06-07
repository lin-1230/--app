import SwiftUI

/// Timeline card for a single dream entry
struct DreamCard: View {
    let dream: Dream
    var onTap: (() -> Void)?
    var onFavoriteToggle: (() -> Void)?

    @State private var isPressed = false

    var body: some View {
        Button {
            HapticManager.lightTap()
            onTap?()
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                // Header: Date + Favorite
                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: dream.dreamTypeIcon)
                            .font(.caption)
                            .foregroundColor(AppTheme.accentLight)

                        if dream.createdAt.isToday {
                            Text(dream.createdAt.timeOnly)
                                .font(.caption)
                                .foregroundColor(AppTheme.textTertiary)
                        } else if dream.createdAt.isYesterday {
                            Text("Yesterday")
                                .font(.caption)
                                .foregroundColor(AppTheme.textTertiary)
                        } else {
                            Text(dream.createdAt.shortDreamFormat)
                                .font(.caption)
                                .foregroundColor(AppTheme.textTertiary)
                        }
                    }

                    Spacer()

                    Button {
                        HapticManager.lightTap()
                        onFavoriteToggle?()
                    } label: {
                        Image(systemName: dream.isFavorite ? "star.fill" : "star")
                            .font(.caption)
                            .foregroundColor(dream.isFavorite ? .yellow : AppTheme.textTertiary)
                    }
                    .buttonStyle(.plain)
                }

                // Title
                Text(dream.title.orPlaceholder)
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)
                    .lineLimit(2)

                // Story preview
                if dream.polishedStory.isNotEmpty {
                    Text(dream.polishedStory)
                        .font(.subheadline)
                        .foregroundColor(AppTheme.textSecondary)
                        .lineLimit(3)
                } else if dream.rawTranscript.isNotEmpty {
                    Text(dream.rawTranscript)
                        .font(.subheadline)
                        .foregroundColor(AppTheme.textSecondary)
                        .lineLimit(3)
                }

                // Emotion tags
                if !dream.emotionNames.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(dream.emotionNames.prefix(5), id: \.self) { emotion in
                                EmotionTag(emotion: emotion)
                            }
                        }
                    }
                }

                // Bottom: AI badge + status + image indicator
                HStack {
                    if dream.wasAIProcessed {
                        HStack(spacing: 4) {
                            Image(systemName: dream.aiProviderIcon)
                                .font(.system(size: 8))
                            Text(dream.aiProvider)
                                .font(.system(size: 9))
                        }
                        .foregroundColor(AppTheme.emotionJoy)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(
                            Capsule()
                                .fill(Color.yellow.opacity(0.12))
                        )
                    } else {
                        StatusBadge(status: dream.analysisStatus)
                    }

                    Spacer()

                    if dream.imageData != nil || dream.imageURL != nil {
                        Image(systemName: "photo.artframe")
                            .font(.caption2)
                            .foregroundColor(AppTheme.accentLight)
                    }
                }
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(AppTheme.cardBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(AppTheme.cardBorder, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .scaleEffect(isPressed ? 0.98 : 1.0)
        .animation(.easeOut(duration: 0.2), value: isPressed)
    }
}

// MARK: - Dream Type Icon

extension Dream {
    var dreamTypeIcon: String {
        switch dreamType {
        case "nightmare": return "moon.zzz.fill"
        case "adventure": return "map.fill"
        case "surreal": return "sparkles"
        case "romantic": return "heart.fill"
        case "mystery": return "magnifyingglass"
        case "recurring": return "arrow.triangle.2.circlepath"
        case "lucid": return "eye.fill"
        default: return "moon.stars.fill"
        }
    }
}

#Preview {
    ZStack {
        GradientBackground()
        ScrollView {
            VStack(spacing: 16) {
                ForEach(Dream.sampleDreams) { dream in
                    DreamCard(dream: dream)
                }
            }
            .padding()
        }
    }
}
