import Foundation
import UserNotifications
import UIKit
import Supabase

/// Handles APNs registration and persists the resulting device token to Supabase.
///
/// Flow:
///   1. Ask the user for notification permission.
///   2. Register with APNs.
///   3. `UIApplicationDelegate.didRegisterForRemoteNotifications` calls `register(token:)`.
///   4. We upsert a `device_tokens` row for the current user.
@MainActor
final class PushService: NSObject, ObservableObject {
    static let shared = PushService()

    @Published private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined

    private let client: SupabaseClient

    init(client: SupabaseClient = SupabaseClientProvider.shared) {
        self.client = client
        super.init()
    }

    func refreshAuthorizationStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        self.authorizationStatus = settings.authorizationStatus
    }

    func requestAuthorization() async {
        do {
            _ = try await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound, .badge])
            await refreshAuthorizationStatus()
            if authorizationStatus == .authorized || authorizationStatus == .provisional {
                await MainActor.run { UIApplication.shared.registerForRemoteNotifications() }
            }
        } catch {
            print("Notification auth error: \(error)")
        }
    }

    /// Called from the AppDelegate when APNs returns a token.
    func register(deviceToken: Data) async {
        let hex = deviceToken.map { String(format: "%02x", $0) }.joined()
        do {
            let userID = try await client.auth.session.user.id
            #if DEBUG
            let environment = "sandbox"
            #else
            let environment = "production"
            #endif
            struct Payload: Encodable {
                let user_id: String
                let apns_token: String
                let environment: String
                let device_model: String
                let app_version: String
                let last_seen_at: String
            }
            let payload = Payload(
                user_id: userID.uuidString,
                apns_token: hex,
                environment: environment,
                device_model: UIDevice.current.model,
                app_version: Bundle.main
                    .object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0",
                last_seen_at: ISO8601DateFormatter().string(from: Date())
            )
            try await client
                .from("device_tokens")
                .upsert(payload, onConflict: "user_id,apns_token")
                .execute()
        } catch {
            print("Push token upsert failed: \(error)")
        }
    }
}

/// UIApplicationDelegateAdaptor entry point that forwards APNs callbacks to `PushService`.
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        Task { await PushService.shared.register(deviceToken: deviceToken) }
    }

    func application(
        _ application: UIApplication,
        didFailToRegisterForRemoteNotificationsWithError error: Error
    ) {
        print("APNs registration failed: \(error)")
    }
}
