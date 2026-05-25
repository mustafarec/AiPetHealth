import Foundation

struct CreateUploadURLRequest: Encodable, Sendable {
    let fileName: String
    let contentType: String
    let fileSizeBytes: Int
    let mediaType: String

    enum CodingKeys: String, CodingKey {
        case fileName = "file_name"
        case contentType = "content_type"
        case fileSizeBytes = "file_size_bytes"
        case mediaType = "media_type"
    }
}

struct CreateUploadURLResponse: Decodable, Sendable {
    let uploadURL: String
    let storagePath: String
    let expiresAt: Date
    let headers: UploadHeaders

    enum CodingKeys: String, CodingKey {
        case uploadURL = "upload_url"
        case storagePath = "storage_path"
        case expiresAt = "expires_at"
        case headers
    }
}

struct UploadHeaders: Decodable, Sendable {
    let contentType: String
    let xUpsert: String?

    enum CodingKeys: String, CodingKey {
        case contentType = "Content-Type"
        case xUpsert = "x-upsert"
    }
}
