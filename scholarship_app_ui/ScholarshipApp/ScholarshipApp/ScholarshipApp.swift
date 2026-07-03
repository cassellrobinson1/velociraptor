import SwiftUI

@main
struct ScholarshipApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var env = AppEnvironment()

    init() {
        CrashReporting.configure()
        AnalyticsService.shared.track(.appLaunched)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(env)
                .task {
                    await PushService.shared.refreshAuthorizationStatus()
                }
        }
    }
}
