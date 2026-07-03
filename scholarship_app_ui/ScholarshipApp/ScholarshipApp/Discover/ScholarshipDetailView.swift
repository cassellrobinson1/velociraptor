import SwiftUI

struct ScholarshipDetailView: View {
    let scholarshipID: UUID
    let onUpdate: (MatchedScholarship) -> Void

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var env: AppEnvironment

    @State private var scholarship: Scholarship?
    @State private var criteria: [ScholarshipCriterion] = []
    @State private var interactionState: MatchedScholarship?
    @State private var loading = true
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            content
                .navigationTitle(scholarship?.name ?? "Scholarship")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close") { dismiss() }
                    }
                    ToolbarItem(placement: .primaryAction) {
                        favoriteButton
                    }
                }
                .task { await load() }
        }
    }

    @ViewBuilder
    private var content: some View {
        if loading {
            ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if let message = errorMessage {
            VStack {
                Text("Something went wrong").font(.headline)
                Text(message).font(.caption).foregroundColor(.secondary)
            }
            .padding()
        } else if let s = scholarship {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header(s)
                    if let desc = s.description, !desc.isEmpty {
                        Text(desc).font(.body)
                    }
                    if !criteria.isEmpty {
                        Text("Criteria").font(.headline)
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(criteria) { c in
                                HStack(alignment: .top, spacing: 8) {
                                    Image(systemName: "checkmark.circle").foregroundColor(.accentColor)
                                    Text(c.display).font(.subheadline)
                                }
                            }
                        }
                    }
                    Spacer(minLength: 24)
                    actionButtons(s)
                }
                .padding()
            }
        }
    }

    private func header(_ s: Scholarship) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if let provider = s.provider {
                Text(provider).font(.subheadline).foregroundColor(.secondary)
            }
            HStack {
                Text(s.amountDisplay)
                    .font(.title3.bold())
                    .foregroundColor(.accentColor)
                Spacer()
                Text("Due \(s.deadlineDisplay)")
                    .font(.subheadline).foregroundColor(.secondary)
            }
        }
    }

    private func actionButtons(_ s: Scholarship) -> some View {
        VStack(spacing: 12) {
            Button {
                Task { await apply(s) }
            } label: {
                Label("Apply", systemImage: "arrow.up.right.square.fill")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)

            Button {
                Task { await toggleSubmitted() }
            } label: {
                Label(
                    interactionState?.isSubmitted == true ? "Undo submitted" : "Mark as submitted",
                    systemImage: interactionState?.isSubmitted == true ? "arrow.uturn.backward" : "checkmark.seal"
                )
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
            }
            .buttonStyle(.bordered)
        }
    }

    private var favoriteButton: some View {
        Button {
            Task { await toggleFavorite() }
        } label: {
            Image(systemName: interactionState?.isFavorited == true ? "heart.fill" : "heart")
                .foregroundColor(.pink)
        }
    }

    private func load() async {
        loading = true
        defer { loading = false }
        do {
            async let s   = env.scholarships.fetchScholarship(id: scholarshipID)
            async let cs  = env.scholarships.fetchCriteria(for: scholarshipID)
            let (sVal, csVal) = try await (s, cs)
            scholarship = sVal
            criteria = csVal
            // Interaction state was passed in via callback path if from Discover;
            // for a fresh fetch (e.g., deep link) we start with an empty stub.
            if interactionState == nil {
                interactionState = MatchedScholarship(
                    id: sVal.id, name: sVal.name, provider: sVal.provider,
                    description: sVal.description,
                    amountMin: sVal.amountMin, amountMax: sVal.amountMax,
                    deadline: sVal.deadline, applicationURL: sVal.applicationURL,
                    matchScore: 0, viewedAt: nil, submittedAt: nil, favoritedAt: nil
                )
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func apply(_ s: Scholarship) async {
        // Only open web URLs. Guards against a poisoned row carrying a
        // non-web scheme (e.g., javascript:, file:, a custom app scheme).
        if let url = URL(string: s.applicationURL),
           let scheme = url.scheme?.lowercased(),
           scheme == "http" || scheme == "https",
           url.host != nil {
            await UIApplication.shared.open(url)
        } else {
            errorMessage = "This scholarship has an invalid application link."
        }
        try? await env.scholarships.markViewed(scholarshipID: s.id)
        if var state = interactionState {
            state = MatchedScholarship(
                id: state.id, name: state.name, provider: state.provider,
                description: state.description,
                amountMin: state.amountMin, amountMax: state.amountMax,
                deadline: state.deadline, applicationURL: state.applicationURL,
                matchScore: state.matchScore,
                viewedAt: Date(), submittedAt: state.submittedAt, favoritedAt: state.favoritedAt
            )
            interactionState = state
            onUpdate(state)
        }
    }

    private func toggleSubmitted() async {
        guard let s = interactionState else { return }
        let willSubmit = !s.isSubmitted
        try? await env.scholarships.markSubmitted(scholarshipID: s.id, submitted: willSubmit)
        let updated = MatchedScholarship(
            id: s.id, name: s.name, provider: s.provider, description: s.description,
            amountMin: s.amountMin, amountMax: s.amountMax, deadline: s.deadline,
            applicationURL: s.applicationURL, matchScore: s.matchScore,
            viewedAt: s.viewedAt ?? Date(),
            submittedAt: willSubmit ? Date() : nil,
            favoritedAt: s.favoritedAt
        )
        interactionState = updated
        onUpdate(updated)
    }

    private func toggleFavorite() async {
        guard let s = interactionState else { return }
        let currentlyFav = s.isFavorited
        try? await env.scholarships.toggleFavorite(
            scholarshipID: s.id, currentlyFavorited: currentlyFav
        )
        let updated = MatchedScholarship(
            id: s.id, name: s.name, provider: s.provider, description: s.description,
            amountMin: s.amountMin, amountMax: s.amountMax, deadline: s.deadline,
            applicationURL: s.applicationURL, matchScore: s.matchScore,
            viewedAt: s.viewedAt, submittedAt: s.submittedAt,
            favoritedAt: currentlyFav ? nil : Date()
        )
        interactionState = updated
        onUpdate(updated)
    }
}
