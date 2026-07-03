import Foundation

/// Lightweight analytics facade.
///
/// The MVP implementation logs to os_log; before TestFlight beta swap in
/// PostHog or Amplitude by wiring their SDK behind the `track(_:properties:)`
/// call and dropping any keys we don't want to send in production.
@MainActor
final class AnalyticsService: ObservableObject {
    static let shared = AnalyticsService()

    enum Event: String {
        case appLaunched
        case signedIn
        case signedOut
        case onboardingCompleted
        case discoverLoaded
        case scholarshipViewed
        case scholarshipApplied
        case scholarshipMarkedSubmitted
        case scholarshipFavorited
        case essayCreated
        case essayEdited
    }

    private init() {}

    func track(_ event: Event, properties: [String: Any] = [:]) {
        #if DEBUG
        print("[analytics] \(event.rawValue) \(properties)")
        #endif
        // TODO: forward to PostHog/Amplitude once SDK is added via SPM.
    }
}
