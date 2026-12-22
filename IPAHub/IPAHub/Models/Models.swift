import Foundation

struct LibraryItem: Identifiable, Codable, Equatable {
    let id: UUID
    let originalName: String
    let storedName: String
    let fileSize: Int64
    let importedAt: Date

    init(id: UUID = UUID(), originalName: String, storedName: String, fileSize: Int64, importedAt: Date = Date()) {
        self.id = id
        self.originalName = originalName
        self.storedName = storedName
        self.fileSize = fileSize
        self.importedAt = importedAt
    }
}

enum CredentialKind: String, Codable {
    case pkcs12
    case provisioningProfile

    var title: String {
        switch self {
        case .pkcs12: return "شهادة P12"
        case .provisioningProfile: return "ملف تعريف"
        }
    }
}

struct CredentialItem: Identifiable, Codable, Equatable {
    let id: UUID
    let originalName: String
    let storedName: String
    let kind: CredentialKind
    let subject: String?
    let importedAt: Date
    let isPasswordStored: Bool

    init(
        id: UUID = UUID(),
        originalName: String,
        storedName: String,
        kind: CredentialKind,
        subject: String? = nil,
        importedAt: Date = Date(),
        isPasswordStored: Bool = false
    ) {
        self.id = id
        self.originalName = originalName
        self.storedName = storedName
        self.kind = kind
        self.subject = subject
        self.importedAt = importedAt
        self.isPasswordStored = isPasswordStored
    }
}
