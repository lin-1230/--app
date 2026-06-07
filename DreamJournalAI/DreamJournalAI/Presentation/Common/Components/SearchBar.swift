import SwiftUI

struct SearchBar: View {
    @Binding var text: String
    var placeholder: String = "Search dreams..."

    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.body)
                .foregroundColor(
                    isFocused ? AppTheme.accentLight : AppTheme.textTertiary
                )
                .animation(.easeOut(duration: 0.2), value: isFocused)

            TextField("", text: $text)
                .focused($isFocused)
                .foregroundColor(AppTheme.textPrimary)
                .font(.body)
                .overlay(alignment: .leading) {
                    if text.isEmpty {
                        Text(placeholder)
                            .foregroundColor(AppTheme.textTertiary)
                            .allowsHitTesting(false)
                    }
                }

            if !text.isEmpty {
                Button {
                    text = ""
                    HapticManager.lightTap()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.body)
                        .foregroundColor(AppTheme.textTertiary)
                }
                .buttonStyle(.plain)
                .transition(.scale.combined(with: .opacity))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(AppTheme.cardBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(
                    isFocused ? AppTheme.accentColor.opacity(0.4) : AppTheme.cardBorder,
                    lineWidth: isFocused ? 1.5 : 1
                )
        )
        .animation(.easeOut(duration: 0.2), value: isFocused)
        .animation(.easeOut(duration: 0.2), value: text.isEmpty)
    }
}

#Preview {
    ZStack {
        GradientBackground()
        VStack(spacing: 20) {
            SearchBar(text: .constant(""))
            SearchBar(text: .constant("Flying dreams"))
        }
        .padding()
    }
}
