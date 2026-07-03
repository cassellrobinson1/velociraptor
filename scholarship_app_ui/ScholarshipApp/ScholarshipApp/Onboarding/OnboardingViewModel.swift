import Foundation

@MainActor
final class OnboardingViewModel: ObservableObject {
    @Published var draft: UserProfile
    @Published var stepIndex: Int = 0
    @Published var isSaving = false
    @Published var errorMessage: String?

    let steps: [String] = [
        "About you",
        "Location & background",
        "Academics",
        "Activities",
        "Finances"
    ]

    private let profiles: ProfileRepository
    private let onFinish: (UserProfile) -> Void

    init(
        draft: UserProfile,
        profiles: ProfileRepository = ProfileRepository(),
        onFinish: @escaping (UserProfile) -> Void
    ) {
        self.draft = draft
        self.profiles = profiles
        self.onFinish = onFinish
    }

    var isLastStep: Bool { stepIndex >= steps.count - 1 }

    func next() {
        if isLastStep {
            Task { await save() }
        } else {
            stepIndex += 1
        }
    }

    func back() {
        stepIndex = max(0, stepIndex - 1)
    }

    func save() async {
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }
        do {
            let saved = try await profiles.saveOnboarding(draft)
            onFinish(saved)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
