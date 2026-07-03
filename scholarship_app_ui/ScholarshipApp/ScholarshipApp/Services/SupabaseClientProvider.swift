import Foundation
import Supabase

enum SupabaseClientProvider {
    static let shared: SupabaseClient = {
        let secrets = SecretsProvider.load()
        return SupabaseClient(
            supabaseURL: secrets.supabaseURL,
            supabaseKey: secrets.supabaseAnonKey
        )
    }()
}
