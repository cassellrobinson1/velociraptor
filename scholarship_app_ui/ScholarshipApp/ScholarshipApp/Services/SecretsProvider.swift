import Foundation

struct Secrets {
    let supabaseURL: URL
    let supabaseAnonKey: String
}

enum SecretsProvider {
    /// Reads Supabase config from `Secrets.plist` bundled in the app.
    /// Fails loudly in debug so we catch a misconfigured build early.
    static func load() -> Secrets {
        guard let url = Bundle.main.url(forResource: "Secrets", withExtension: "plist"),
              let data = try? Data(contentsOf: url),
              let plist = try? PropertyListSerialization.propertyList(
                from: data, options: [], format: nil
              ) as? [String: Any],
              let urlString = plist["SUPABASE_URL"] as? String,
              let supabaseURL = URL(string: urlString),
              let anonKey = plist["SUPABASE_ANON_KEY"] as? String,
              !anonKey.isEmpty
        else {
            fatalError(
                "Missing Secrets.plist with SUPABASE_URL and SUPABASE_ANON_KEY. " +
                "Copy Secrets.example.plist to Secrets.plist and fill in your Supabase project keys."
            )
        }
        return Secrets(supabaseURL: supabaseURL, supabaseAnonKey: anonKey)
    }
}
