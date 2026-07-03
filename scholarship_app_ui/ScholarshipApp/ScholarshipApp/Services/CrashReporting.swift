import Foundation

/// Crash reporting seam.
///
/// Left as a facade so we can swap in Sentry (recommended) or Firebase Crashlytics
/// before TestFlight beta without touching call sites. To enable Sentry:
///   1. Add the SentrySDK package via SPM (URL: https://github.com/getsentry/sentry-cocoa).
///   2. In `configure()` below, call:
///        SentrySDK.start { options in
///            options.dsn = "https://...@sentry.io/..."
///            options.tracesSampleRate = 0.2
///            options.attachViewHierarchy = true
///        }
///   3. Optionally replace the `capture(_:)` stub with `SentrySDK.capture(error:)`.
enum CrashReporting {
    static func configure() {
        #if DEBUG
        print("[crash] configure() no-op in DEBUG")
        #endif
    }

    static func capture(_ error: Error, context: [String: Any] = [:]) {
        #if DEBUG
        print("[crash] captured error: \(error) \(context)")
        #endif
    }
}
