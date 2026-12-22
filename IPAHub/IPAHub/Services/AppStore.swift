import Foundation
import Combine

@MainActor
final class AppStore: ObservableObject {
    @Published private(set) var applications: [LibraryItem] = []
    @Published private(set) var credentials: [CredentialItem] = []

    private let fileManager = FileManager.default
    private let certificateInspector = CertificateInspector()
    private let keychain = KeychainStore()
    private let rootDirectory: URL
    private let applicationsDirectory: URL
    private let credentialsDirectory: URL
    private let metadataURL: URL

    init() {
        let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        rootDirectory = base.appendingPathComponent("IPAHubData", isDirectory: true)
        applicationsDirectory = rootDirectory.appendingPathComponent("Applications", isDirectory: true)
        credentialsDirectory = rootDirectory.appendingPathComponent("Credentials", isDirectory: true)
        metadataURL = rootDirectory.appendingPathComponent("metadata.json")

        do {
            try ensureDirectories()
            loadMetadata()
        } catch {
            // The UI remains usable; the next import will surface a readable error.
        }
    }

    var totalApplicationSize: Int64 {
        applications.reduce(0) { $0 + $1.fileSize }
    }

    func applicationURL(for item: LibraryItem) -> URL {
        applicationsDirectory.appendingPathComponent(item.storedName)
    }

    func credentialURL(for item: CredentialItem) -> URL {
        credentialsDirectory.appendingPathComponent(item.storedName)
    }

    func importIPAs(from urls: [URL]) throws {
        guard !urls.isEmpty else { return }
        try ensureDirectories()
        var imported: [LibraryItem] = []
        var failures: [String] = []

        for sourceURL in urls {
            guard sourceURL.pathExtension.lowercased() == "ipa" else {
                failures.append("\(sourceURL.lastPathComponent): ليس ملف IPA")
                continue
            }
            do {
                let destinationName = uniqueStoredName(for: sourceURL.lastPathComponent)
                let destination = applicationsDirectory.appendingPathComponent(destinationName)
                try copyExternalFile(sourceURL, to: destination)
                let values = try destination.resourceValues(forKeys: [.fileSizeKey])
                let item = LibraryItem(
                    originalName: sourceURL.lastPathComponent,
                    storedName: destinationName,
                    fileSize: Int64(values.fileSize ?? 0)
                )
                imported.append(item)
            } catch {
                failures.append("\(sourceURL.lastPathComponent): \(error.localizedDescription)")
            }
        }

        applications.insert(contentsOf: imported, at: 0)
        try saveMetadata()
        if !failures.isEmpty {
            throw ImportError.partialFailure(importedCount: imported.count, details: failures.joined(separator: "\n"))
        }
    }

    func stageP12(from sourceURL: URL) throws -> URL {
        guard sourceURL.pathExtension.lowercased() == "p12" || sourceURL.pathExtension.lowercased() == "pfx" else {
            throw ImportError.unsupportedFile("اختر ملف شهادة P12 أو PFX.")
        }
        try ensureDirectories()
        let stagedName = "pending-\(UUID().uuidString).\(sourceURL.pathExtension.lowercased())"
        let destination = credentialsDirectory.appendingPathComponent(stagedName)
        try copyExternalFile(sourceURL, to: destination)
        return destination
    }

    func commitP12(at stagedURL: URL, originalName: String, password: String) throws {
        let subject = try certificateInspector.inspectPKCS12(at: stagedURL, password: password)
        let id = UUID()
        try keychain.save(password: password, for: id)
        let item = CredentialItem(
            id: id,
            originalName: originalName,
            storedName: stagedURL.lastPathComponent,
            kind: .pkcs12,
            subject: subject,
            isPasswordStored: true
        )
        credentials.insert(item, at: 0)
        do {
            try saveMetadata()
        } catch {
            keychain.deletePassword(for: id)
            credentials.removeAll { $0.id == id }
            throw error
        }
    }

    func discardStagedFile(at url: URL?) {
        guard let url else { return }
        try? fileManager.removeItem(at: url)
    }

    func importProvisioningProfiles(from urls: [URL]) throws {
        guard !urls.isEmpty else { return }
        try ensureDirectories()
        var imported: [CredentialItem] = []
        var failures: [String] = []

        for sourceURL in urls {
            guard sourceURL.pathExtension.lowercased() == "mobileprovision" else {
                failures.append("\(sourceURL.lastPathComponent): ليس ملف تعريف mobileprovision")
                continue
            }
            do {
                let storedName = uniqueStoredName(for: sourceURL.lastPathComponent)
                let destination = credentialsDirectory.appendingPathComponent(storedName)
                try copyExternalFile(sourceURL, to: destination)
                imported.append(CredentialItem(
                    originalName: sourceURL.lastPathComponent,
                    storedName: storedName,
                    kind: .provisioningProfile,
                    subject: "تم حفظ الملف؛ لم يتم تحليل محتوياته في هذا الإصدار"
                ))
            } catch {
                failures.append("\(sourceURL.lastPathComponent): \(error.localizedDescription)")
            }
        }

        credentials.insert(contentsOf: imported, at: 0)
        try saveMetadata()
        if !failures.isEmpty {
            throw ImportError.partialFailure(importedCount: imported.count, details: failures.joined(separator: "\n"))
        }
    }

    func deleteApplication(_ item: LibraryItem) throws {
        try fileManager.removeItem(at: applicationURL(for: item))
        applications.removeAll { $0.id == item.id }
        try saveMetadata()
    }

    func deleteCredential(_ item: CredentialItem) throws {
        try fileManager.removeItem(at: credentialURL(for: item))
        if item.kind == .pkcs12 {
            keychain.deletePassword(for: item.id)
        }
        credentials.removeAll { $0.id == item.id }
        try saveMetadata()
    }

    private func ensureDirectories() throws {
        try fileManager.createDirectory(at: rootDirectory, withIntermediateDirectories: true)
        try fileManager.createDirectory(at: applicationsDirectory, withIntermediateDirectories: true)
        try fileManager.createDirectory(at: credentialsDirectory, withIntermediateDirectories: true)
    }

    private func copyExternalFile(_ sourceURL: URL, to destinationURL: URL) throws {
        let didAccess = sourceURL.startAccessingSecurityScopedResource()
        defer {
            if didAccess { sourceURL.stopAccessingSecurityScopedResource() }
        }
        try fileManager.copyItem(at: sourceURL, to: destinationURL)
    }

    private func uniqueStoredName(for originalName: String) -> String {
        "\(UUID().uuidString)-\(originalName.replacingOccurrences(of: "/", with: "_"))"
    }

    private func loadMetadata() throws {
        guard fileManager.fileExists(atPath: metadataURL.path) else { return }
        let data = try Data(contentsOf: metadataURL)
        let decoder = JSONDecoder()
        let snapshot = try decoder.decode(StoreSnapshot.self, from: data)
        applications = snapshot.applications.filter { fileManager.fileExists(atPath: applicationURL(for: $0).path) }
        credentials = snapshot.credentials.filter { fileManager.fileExists(atPath: credentialURL(for: $0).path) }
    }

    private func saveMetadata() throws {
        try ensureDirectories()
        let snapshot = StoreSnapshot(applications: applications, credentials: credentials)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(snapshot)
        try data.write(to: metadataURL, options: [.atomic, .completeFileProtection])
    }

    private struct StoreSnapshot: Codable {
        let applications: [LibraryItem]
        let credentials: [CredentialItem]
    }

    enum ImportError: LocalizedError {
        case unsupportedFile(String)
        case partialFailure(importedCount: Int, details: String)

        var errorDescription: String? {
            switch self {
            case .unsupportedFile(let message): return message
            case .partialFailure(let importedCount, let details):
                return "تم استيراد \(importedCount) ملف(ات)، وتعذر استيراد بعض الملفات:\n\(details)"
            }
        }
    }
}
