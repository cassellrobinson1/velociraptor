import SwiftUI

struct OnboardingFlowView: View {
    @StateObject private var viewModel: OnboardingViewModel

    init(initialDraft: UserProfile, onFinish: @escaping (UserProfile) -> Void) {
        _viewModel = StateObject(wrappedValue: OnboardingViewModel(
            draft: initialDraft, onFinish: onFinish
        ))
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ProgressView(value: Double(viewModel.stepIndex + 1),
                             total: Double(viewModel.steps.count))
                    .padding()

                Text(viewModel.steps[viewModel.stepIndex])
                    .font(.title2.bold())
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)

                Form {
                    switch viewModel.stepIndex {
                    case 0: aboutYouSection
                    case 1: locationSection
                    case 2: academicsSection
                    case 3: activitiesSection
                    default: financesSection
                    }
                }

                if let error = viewModel.errorMessage {
                    Text(error).foregroundColor(.red).font(.callout).padding(.horizontal)
                }

                HStack {
                    if viewModel.stepIndex > 0 {
                        Button("Back") { viewModel.back() }
                            .buttonStyle(.bordered)
                    }
                    Spacer()
                    Button(viewModel.isLastStep ? "Finish" : "Next") {
                        viewModel.next()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(viewModel.isSaving)
                }
                .padding()
            }
            .navigationTitle("Get started")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - Steps

    private var aboutYouSection: some View {
        Section {
            TextField("First name", text: bindingString(\.firstName))
                .textContentType(.givenName)
            TextField("Last name",  text: bindingString(\.lastName))
                .textContentType(.familyName)
            DatePicker("Birth date",
                       selection: Binding(
                           get: { viewModel.draft.birthDate ?? defaultBirthDate },
                           set: { viewModel.draft.birthDate = $0 }
                       ),
                       displayedComponents: .date)
            Picker("Gender", selection: Binding(
                get: { viewModel.draft.gender ?? .preferNotToSay },
                set: { viewModel.draft.gender = $0 }
            )) {
                ForEach(Gender.allCases) { g in Text(g.displayName).tag(g) }
            }
        }
    }

    private var locationSection: some View {
        Section {
            TextField("City", text: bindingString(\.city))
            TextField("State (2-letter, e.g., CA)", text: bindingString(\.state))
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
            TagsEditor(title: "Ethnicities (comma separated)",
                       tags: bindingArray(\.ethnicities))
            Toggle("First-generation college student", isOn: $viewModel.draft.firstGenCollege)
            Toggle("Military veteran",                  isOn: $viewModel.draft.veteranStatus)
            Toggle("Documented disability",             isOn: $viewModel.draft.disabilityStatus)
        }
    }

    private var academicsSection: some View {
        Section {
            Picker("Degree level", selection: Binding(
                get: { viewModel.draft.degreeLevel ?? .bachelor },
                set: { viewModel.draft.degreeLevel = $0 }
            )) {
                ForEach(DegreeLevel.allCases) { d in Text(d.displayName).tag(d) }
            }
            TextField("Field of study", text: bindingString(\.degreeField))
            TextField("School (optional)", text: bindingString(\.school))
            HStack {
                Text("GPA")
                Spacer()
                TextField("e.g., 3.5", value: $viewModel.draft.gpa, format: .number)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 100)
            }
        }
    }

    private var activitiesSection: some View {
        Section {
            TagsEditor(title: "Sports (comma separated)",
                       tags: bindingArray(\.sports))
            TagsEditor(title: "Extracurriculars (comma separated)",
                       tags: bindingArray(\.extracurriculars))
        }
    }

    private var financesSection: some View {
        Section {
            Picker("Household income", selection: Binding(
                get: { viewModel.draft.householdIncomeBracket ?? .preferNotToSay },
                set: { viewModel.draft.householdIncomeBracket = $0 }
            )) {
                ForEach(IncomeBracket.allCases) { b in Text(b.displayName).tag(b) }
            }
            TextField("Anything else worth noting?",
                      text: bindingString(\.notes),
                      axis: .vertical)
                .lineLimit(3...6)
        }
    }

    // MARK: - Helpers

    private var defaultBirthDate: Date {
        Calendar.current.date(byAdding: .year, value: -18, to: Date()) ?? Date()
    }

    private func bindingString(_ keyPath: WritableKeyPath<UserProfile, String?>) -> Binding<String> {
        Binding(
            get: { viewModel.draft[keyPath: keyPath] ?? "" },
            set: { viewModel.draft[keyPath: keyPath] = $0.isEmpty ? nil : $0 }
        )
    }

    private func bindingArray(_ keyPath: WritableKeyPath<UserProfile, [String]>) -> Binding<[String]> {
        Binding(
            get: { viewModel.draft[keyPath: keyPath] },
            set: { viewModel.draft[keyPath: keyPath] = $0 }
        )
    }
}

private struct TagsEditor: View {
    let title: String
    @Binding var tags: [String]
    @State private var raw: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.footnote).foregroundColor(.secondary)
            TextField("Add and press comma or return", text: $raw, axis: .vertical)
                .onChange(of: raw) { _, newValue in
                    commit(newValue)
                }
                .onSubmit { commit(raw) }
            if !tags.isEmpty {
                HStack {
                    ForEach(tags, id: \.self) { tag in
                        Text(tag)
                            .font(.caption)
                            .padding(.vertical, 4).padding(.horizontal, 8)
                            .background(Color.accentColor.opacity(0.15))
                            .clipShape(Capsule())
                    }
                }
            }
        }
        .onAppear { raw = tags.joined(separator: ", ") }
    }

    private func commit(_ value: String) {
        let parts = value.split(whereSeparator: { $0 == "," || $0.isNewline })
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        tags = Array(Set(parts)).sorted()
    }
}
