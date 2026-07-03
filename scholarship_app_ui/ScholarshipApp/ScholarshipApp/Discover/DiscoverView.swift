import SwiftUI

struct DiscoverView: View {
    @StateObject private var viewModel = DiscoverViewModel()
    @State private var selectedID: UUID?
    @Environment(\.pendingDeepLink) private var pendingDeepLink

    private let columns = [GridItem(.adaptive(minimum: 160), spacing: 16)]

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Discover")
                .searchable(text: $viewModel.searchText, prompt: "Search scholarships")
                .refreshable { await viewModel.refresh() }
                .task { await viewModel.load() }
                .task(id: pendingDeepLink) { handleDeepLink() }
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

    private func handleDeepLink() {
        guard let url = pendingDeepLink,
              url.scheme == "scholarshipapp",
              url.host == "scholarship",
              let idString = url.pathComponents.dropFirst().first,
              let id = UUID(uuidString: idString)
        else { return }
        selectedID = id
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.loadState {
        case .idle, .loading where viewModel.matches.isEmpty:
            ProgressView("Finding your matches…").padding(.top, 80)
        case .failed(let message) where viewModel.matches.isEmpty:
            VStack(spacing: 12) {
                Image(systemName: "exclamationmark.triangle").font(.largeTitle)
                Text("Couldn't load scholarships")
                Text(message).font(.caption).foregroundColor(.secondary)
                Button("Retry") { Task { await viewModel.load() } }
                    .buttonStyle(.borderedProminent)
            }
            .padding()
        default:
            ScrollView {
                if viewModel.filteredMatches.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "sparkles").font(.largeTitle)
                        Text("No matches yet")
                            .font(.headline)
                        Text("Update your profile to unlock more scholarships.")
                            .font(.subheadline).foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 80).padding(.horizontal)
                } else {
                    LazyVGrid(columns: columns, spacing: 16) {
                        ForEach(viewModel.filteredMatches) { match in
                            Button {
                                selectedID = match.id
                            } label: {
                                ScholarshipCard(scholarship: match)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding()
                }
            }
        }
    }
}

private struct IDBox: Identifiable { let id: UUID }
