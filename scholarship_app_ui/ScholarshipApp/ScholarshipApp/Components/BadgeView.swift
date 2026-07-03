import SwiftUI

struct BadgeView: View {
    enum Kind {
        case viewed, submitted, favorited

        var symbol: String {
            switch self {
            case .viewed:    return "eye.fill"
            case .submitted: return "checkmark.seal.fill"
            case .favorited: return "heart.fill"
            }
        }
        var tint: Color {
            switch self {
            case .viewed:    return .gray
            case .submitted: return .green
            case .favorited: return .pink
            }
        }
        var accessibilityLabel: String {
            switch self {
            case .viewed:    return "Viewed"
            case .submitted: return "Submitted"
            case .favorited: return "Favorited"
            }
        }
    }

    let kinds: [Kind]

    var body: some View {
        HStack(spacing: 4) {
            ForEach(kinds, id: \.symbol) { kind in
                Image(systemName: kind.symbol)
                    .foregroundColor(kind.tint)
                    .accessibilityLabel(kind.accessibilityLabel)
            }
        }
        .font(.caption)
        .padding(.vertical, 4).padding(.horizontal, 6)
        .background(.ultraThinMaterial)
        .clipShape(Capsule())
    }
}
