import SwiftUI

/// Top-level router. Reacts to auth state and profile onboarding status.
struct RootView: View {
    @EnvironmentObject private var env: AppEnvironment
    @ObservedObject private var auth = AuthRepository.shared
    @State private var profile: UserProfile?
    @State private var isLoadingProfile = false
    @State private var pendingDeepLink: URL?

    var body: some View {
        Group {
            if auth.isBootstrapping {
                SplashScreenView()
            } else if auth.session == nil {
                AuthView()
            } else if isLoadingProfile {
                SplashScreenView()
            } else if let profile, profile.isOnboarded {
                MainTabView()
                    .environment(\.currentProfile, profile)
                    .environment(\.pendingDeepLink, pendingDeepLink)
                    .onAppear { pendingDeepLink = nil }
            } else {
                OnboardingFlowView(
                    initialDraft: profile ?? UserProfile.empty(id: auth.session?.user.id ?? UUID())
                ) { saved in
                    self.profile = saved
                }
            }
        }
        .task {
            await auth.bootstrap()
        }
        .task(id: auth.session?.user.id) {
            await loadProfileIfNeeded()
        }
        .onOpenURL { url in
            // Deep link format: scholarshipapp://scholarship/<uuid>
            pendingDeepLink = url
        }
    }

    private func loadProfileIfNeeded() async {
        guard auth.session != nil else {
            profile = nil
            return
        }
        isLoadingProfile = true
        defer { isLoadingProfile = false }
        do {
            profile = try await env.profiles.fetchCurrentProfile()
        } catch {
            // Profile trigger auto-inserts on user create; a miss here means
            // the DB isn't reachable. Treat as no profile so onboarding shows.
            profile = nil
        }
    }
}

private struct CurrentProfileKey: EnvironmentKey {
    static let defaultValue: UserProfile? = nil
}

private struct PendingDeepLinkKey: EnvironmentKey {
    static let defaultValue: URL? = nil
}

extension EnvironmentValues {
    var currentProfile: UserProfile? {
        get { self[CurrentProfileKey.self] }
        set { self[CurrentProfileKey.self] = newValue }
    }

    var pendingDeepLink: URL? {
        get { self[PendingDeepLinkKey.self] }
        set { self[PendingDeepLinkKey.self] = newValue }
    }
}
