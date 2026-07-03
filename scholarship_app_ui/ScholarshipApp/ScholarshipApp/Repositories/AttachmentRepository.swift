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
        let path = "\(userID.uuidString)/\(UUID().uuidString)-\(filename)"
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
            filename: filename,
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
}
