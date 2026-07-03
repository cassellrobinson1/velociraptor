import Foundation
import Supabase

@MainActor
final class AttachmentRepository: ObservableObject {
    private let client: SupabaseClient
    private let bucket: String

    init(client: SupabaseClient = SupabaseClientProvider.shared, bucket: String = "attachments") {
        self.client = client
        self.bucket = bucket
    }

    struct AttachmentRow: Codable, Identifiable {
        let id: UUID
        let userID: UUID
        let storageBucket: String
        let storagePath: String
        let filename: String
        let mimeType: String
        let sizeBytes: Int64
        let kind: String
        let createdAt: Date

        enum CodingKeys: String, CodingKey {
            case id
            case userID = "user_id"
            case storageBucket = "storage_bucket"
            case storagePath = "storage_path"
            case filename
            case mimeType = "mime_type"
            case sizeBytes = "size_bytes"
            case kind
            case createdAt = "created_at"
        }
    }

    func list() async throws -> [AttachmentRow] {
        let userID = try await client.auth.session.user.id
        let rows: [AttachmentRow] = try await client
            .from("attachments")
            .select()
            .eq("user_id", value: userID.uuidString)
            .order("created_at", ascending: false)
            .execute()
            .value
        return rows
    }

    /// Uploads bytes to Supabase Storage and inserts a metadata row.
    func upload(data: Data, filename: String, mimeType: String, kind: String) async throws -> AttachmentRow {
        let userID = try await client.auth.session.user.id
        // Sanitize the filename so it can't alter the storage key (path
        // traversal, leading slashes, control chars). The user-folder prefix
        // must stay `<user_id>/` for the storage RLS policy to match.
        let safeName = Self.sanitizeFilename(filename)
        let path = "\(userID.uuidString)/\(UUID().uuidString)-\(safeName)"
        _ = try await client.storage
            .from(bucket)
            .upload(path: path, file: data, options: FileOptions(contentType: mimeType, upsert: false))

        struct InsertPayload: Encodable {
            let user_id: String
            let storage_bucket: String
            let storage_path: String
            let filename: String
            let mime_type: String
            let size_bytes: Int64
            let kind: String
        }
        let payload = InsertPayload(
            user_id: userID.uuidString,
            storage_bucket: bucket,
            storage_path: path,
            filename: safeName,
            mime_type: mimeType,
            size_bytes: Int64(data.count),
            kind: kind
        )
        let saved: AttachmentRow = try await client
            .from("attachments")
            .insert(payload)
            .select()
            .single()
            .execute()
            .value
        return saved
    }

    func delete(row: AttachmentRow) async throws {
        _ = try await client.storage.from(row.storageBucket).remove(paths: [row.storagePath])
        try await client
            .from("attachments")
            .delete()
            .eq("id", value: row.id.uuidString)
            .execute()
    }

    func signedURL(for row: AttachmentRow, expiresIn seconds: Int = 3600) async throws -> URL {
        try await client.storage
            .from(row.storageBucket)
            .createSignedURL(path: row.storagePath, expiresIn: seconds)
    }

    /// Strips path separators and control characters, collapses to a safe
    /// charset, and caps length so a filename can never escape its folder or
    /// break the storage key.
    static func sanitizeFilename(_ raw: String) -> String {
        let base = (raw as NSString).lastPathComponent
        let allowed = CharacterSet(charactersIn:
            "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._- ")
        let cleaned = String(base.unicodeScalars.map { allowed.contains($0) ? Character($0) : "_" })
            .trimmingCharacters(in: CharacterSet(charactersIn: " ._"))
        let collapsed = cleaned.replacingOccurrences(
            of: "_{2,}", with: "_", options: .regularExpression
        )
        let safe = collapsed.isEmpty ? "file" : collapsed
        return String(safe.prefix(120))
    }
}
