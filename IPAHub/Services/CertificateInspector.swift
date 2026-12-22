import Foundation
import Security

struct CertificateInspector {
    enum InspectionError: LocalizedError {
        case unreadableFile
        case invalidPasswordOrCertificate
        case missingIdentity
        case certificateReadFailed(OSStatus)

        var errorDescription: String? {
            switch self {
            case .unreadableFile:
                return "تعذر قراءة ملف الشهادة."
            case .invalidPasswordOrCertificate:
                return "تعذر فتح الشهادة. تأكد من كلمة المرور وأن الملف بصيغة P12 صحيحة."
            case .missingIdentity:
                return "لم يتم العثور على هوية توقيع داخل ملف P12."
            case .certificateReadFailed(let status):
                return "تعذر قراءة بيانات الشهادة (رمز النظام: \(status))."
            }
        }
    }

    /// Validates a PKCS#12 file and returns its certificate subject summary.
    /// This validates the file only; it does not sign an IPA.
    func inspectPKCS12(at url: URL, password: String) throws -> String {
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch {
            throw InspectionError.unreadableFile
        }

        var importedItems: CFArray?
        let options = [kSecImportExportPassphrase as String: password] as CFDictionary
        let status = SecPKCS12Import(data as CFData, options, &importedItems)
        guard status == errSecSuccess else {
            throw InspectionError.invalidPasswordOrCertificate
        }

        guard
            let entries = importedItems as? [[String: Any]],
            let firstEntry = entries.first,
            let identity = firstEntry[kSecImportItemIdentity as String] as? SecIdentity
        else {
            throw InspectionError.missingIdentity
        }

        var certificate: SecCertificate?
        let certificateStatus = SecIdentityCopyCertificate(identity, &certificate)
        guard certificateStatus == errSecSuccess, let certificate else {
            throw InspectionError.certificateReadFailed(certificateStatus)
        }

        return (SecCertificateCopySubjectSummary(certificate) as String?) ?? "شهادة بدون اسم ظاهر"
    }
}
