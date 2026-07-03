import SwiftUI

struct FavoritesView: View {
    @StateObject private var viewModel = FavoritesViewModel()
    @State private var selectedID: UUID?

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Favorites")
                .task { await viewModel.load() }
                .refreshable { await viewModel.load() }
                .sheet(item: Binding(
                    get: { selectedID.map { IDBox(id: $0) } },
                    set: { selectedID = $0?.id }
                )) { box in
                    ScholarshipDetailView(scholarshipID: box.id) { updated in
                        viewModel.applyLocalUpdate(id: box.id) { _ in updated }
                    }
                }
        }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.isLoading && viewModel.favorites.isEmpty {
            ProgressView().padding(.top, 80)
        } else if viewModel.favorites.isEmpty {
            VStack(spacing: 12) {
                Image(systemName: "heart").font(.largeTitle).foregroundColor(.pink)
                Text("No favorites yet").font(.headline)
                Text("Tap the heart on any scholarship to save it here.")
                    .font(.subheadline).foregroundColor(.secondary)
                    .multilineTextAlignment(.center).padding(.horizontal)
            }
            .padding(.top, 80)
        } else {
            List {
                ForEach(viewModel.favorites) { fav in
                    Button {
                        selectedID = fav.id
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(fav.name).font(.headline)
                                Spacer()
                                Text(fav.asScholarship.amountDisplay).font(.subheadline.bold())
                            }
                            HStack(spacing: 8) {
                                if let provider = fav.provider {
                                    Text(provider).font(.caption).foregroundColor(.secondary)
                                }
                                Spacer()
                                if fav.isSubmitted {
                                    Label("Submitted", systemImage: "checkmark.seal.fill")
                                        .font(.caption2).foregroundColor(.green)
                                }
                                Text("Due \(fav.asScholarship.deadlineDisplay)")
                                    .font(.caption).foregroundColor(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

private struct IDBox: Identifiable { let id: UUID }
