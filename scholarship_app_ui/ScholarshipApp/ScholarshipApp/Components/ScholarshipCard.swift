import SwiftUI

/// Compact card for a matched scholarship. Shows amount, deadline, and
/// per-user state badges (viewed / submitted / favorited).
struct ScholarshipCard: View {
    let scholarship: MatchedScholarship

    var body: some View {
        ZStack(alignment: .topTrailing) {
            VStack(alignment: .leading, spacing: 8) {
                Image("Scholarship_App_logo")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 90)
                    .frame(maxWidth: .infinity)
                    .background(Color(.tertiarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 10))

                Text(scholarship.name)
                    .font(.headline)
                    .lineLimit(2)

                if let provider = scholarship.provider {
                    Text(provider).font(.caption).foregroundColor(.secondary).lineLimit(1)
                }

                HStack {
                    Text(scholarship.asScholarship.amountDisplay)
                        .font(.subheadline.bold())
                        .foregroundColor(.accentColor)
                    Spacer()
                    if let days = scholarship.asScholarship.daysUntilDeadline {
                        Text(days <= 0 ? "Due today" : "\(days)d left")
                            .font(.caption2)
                            .padding(.vertical, 3).padding(.horizontal, 6)
                            .background(days <= 7 ? Color.red.opacity(0.15) : Color.gray.opacity(0.15))
                            .foregroundColor(days <= 7 ? .red : .secondary)
                            .clipShape(Capsule())
                    }
                }
            }
            .padding(12)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))

            let badgeKinds = collectBadges()
            if !badgeKinds.isEmpty {
                BadgeView(kinds: badgeKinds)
                    .padding(8)
            }
        }
    }

    private func collectBadges() -> [BadgeView.Kind] {
        var out: [BadgeView.Kind] = []
        if scholarship.isFavorited { out.append(.favorited) }
        if scholarship.isSubmitted { out.append(.submitted) }
        else if scholarship.isViewed { out.append(.viewed) }
        return out
    }
}
