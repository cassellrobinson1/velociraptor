import SwiftUI

struct ProfileView: View {
    @StateObject private var viewModel = ProfileViewModel()
    @State private var showDeleteConfirm = false

    var body: some View {
        NavigationStack {
            Form {
                if var draft = viewModel.draft {
                    Section("You") {
                        TextField("First name", text: bind(\.firstName, draft: draft))
                        TextField("Last name",  text: bind(\.lastName, draft: draft))
                        TextField("City",       text: bind(\.city, draft: draft))
                        TextField("State (2-letter)", text: bind(\.state, draft: draft))
                            .textInputAutocapitalization(.characters)
                    }
                    Section("Academics") {
                        Picker("Degree level", selection: Binding(
                            get: { draft.degreeLevel ?? .bachelor },
                            set: { updated in var d = draft; d.degreeLevel = updated; viewModel.draft = d }
                        )) {
                            ForEach(DegreeLevel.allCases) { d in Text(d.displayName).tag(d) }
                        }
                        TextField("Field of study", text: bind(\.degreeField, draft: draft))
                        HStack {
                            Text("GPA")
                            Spacer()
                            TextField("e.g., 3.5", value: Binding(
                                get: { draft.gpa },
                                set: { updated in var d = draft; d.gpa = updated; viewModel.draft = d }
                            ), format: .number)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                                .frame(width: 100)
                        }
                    }
                    Section("Background") {
                        Toggle("First-generation college", isOn: Binding(
                            get: { draft.firstGenCollege },
                            set: { updated in var d = draft; d.firstGenCollege = updated; viewModel.draft = d }
                        ))
                        Toggle("Veteran", isOn: Binding(
                            get: { draft.veteranStatus },
                            set: { updated in var d = draft; d.veteranStatus = updated; viewModel.draft = d }
                        ))
                        Toggle("Disability", isOn: Binding(
                            get: { draft.disabilityStatus },
                            set: { updated in var d = draft; d.disabilityStatus = updated; viewModel.draft = d }
                        ))
                    }
                    if let info = viewModel.infoMessage {
                        Section { Text(info).foregroundColor(.green) }
                    }
                    if let error = viewModel.errorMessage {
                        Section { Text(error).foregroundColor(.red) }
                    }
                    Section {
                        Button { Task { await viewModel.save() } } label: {
                            HStack {
                                if viewModel.isSaving { ProgressView() }
                                Text("Save changes").frame(maxWidth: .infinity)
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(viewModel.isSaving)
                    }
                    Section {
                        Button("Sign out", role: .destructive) {
                            Task { await viewModel.signOut() }
                        }
                        Button("Delete account", role: .destructive) {
                            showDeleteConfirm = true
                        }
                    }
                } else {
                    ProgressView().frame(maxWidth: .infinity)
                }
            }
            .navigationTitle("Profile")
            .task { await viewModel.load() }
            .confirmationDialog(
                "Delete your account?",
                isPresented: $showDeleteConfirm,
                titleVisibility: .visible
            ) {
                Button("Delete permanently", role: .destructive) {
                    Task { await viewModel.deleteAccount() }
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("This removes your profile, essays, and interaction history. It cannot be undone.")
            }
        }
    }

    private func bind(_ keyPath: WritableKeyPath<UserProfile, String?>, draft: UserProfile) -> Binding<String> {
        Binding(
            get: { viewModel.draft?[keyPath: keyPath] ?? "" },
            set: { updated in
                var d = viewModel.draft ?? draft
                d[keyPath: keyPath] = updated.isEmpty ? nil : updated
                viewModel.draft = d
            }
        )
    }
}
