import SwiftUI
import UniformTypeIdentifiers

private struct PendingP12: Identifiable {
    let id = UUID()
    let stagedURL: URL
    let originalName: String
}

struct CredentialsView: View {
    @EnvironmentObject private var store: AppStore
    @State private var isP12ImporterPresented = false
    @State private var isProfileImporterPresented = false
    @State private var pendingP12: PendingP12?
    @State private var errorMessage: String?
    @State private var credentialToDelete: CredentialItem?
    @State private var statusMessage: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                importPanel
                if store.credentials.isEmpty {
                    Spacer()
                    Image(systemName: "checkmark.seal")
                        .font(.system(size: 42))
                        .foregroundStyle(.cyan)
                    Text("لا توجد شهادات مستوردة")
                        .font(.headline)
                    Text("صدّر ملف الشهادة من SideStore إلى تطبيق الملفات، ثم استورده هنا.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 28)
                    Spacer()
                } else {
                    List {
                        Section("العناصر المستوردة") {
                            ForEach(store.credentials) { credential in
                                CredentialRow(item: credential)
                                    .swipeActions(edge: .trailing) {
                                        Button(role: .destructive) {
                                            credentialToDelete = credential
                                        } label: {
                                            Label("حذف", systemImage: "trash")
                                        }
                                    }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .background(Color.black)
            .navigationTitle("الشهادات")
            .fileImporter(
                isPresented: $isP12ImporterPresented,
                allowedContentTypes: [.pkcs12],
                allowsMultipleSelection: false,
                onCompletion: handleP12Selection
            )
            .fileImporter(
                isPresented: $isProfileImporterPresented,
                allowedContentTypes: [.data],
                allowsMultipleSelection: true,
                onCompletion: handleProfileSelection
            )
            .sheet(item: $pendingP12) { pending in
                P12PasswordSheet(
                    fileName: pending.originalName,
                    onImport: { password in
                        do {
                            try store.commitP12(at: pending.stagedURL, originalName: pending.originalName, password: password)
                            statusMessage = "تم التحقق من الشهادة واستيرادها بنجاح."
                            pendingP12 = nil
                            return nil
                        } catch {
                            return error.localizedDescription
                        }
                    },
                    onCancel: {
                        store.discardStagedFile(at: pending.stagedURL)
                        pendingP12 = nil
                    }
                )
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
                .interactiveDismissDisabled()
            }
            .alert("تعذر إكمال العملية", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("حسناً", role: .cancel) { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "حدث خطأ غير معروف.")
            }
            .alert("تمت العملية", isPresented: Binding(
                get: { statusMessage != nil },
                set: { if !$0 { statusMessage = nil } }
            )) {
                Button("حسناً", role: .cancel) { statusMessage = nil }
            } message: {
                Text(statusMessage ?? "")
            }
            .confirmationDialog("حذف العنصر؟", isPresented: Binding(
                get: { credentialToDelete != nil },
                set: { if !$0 { credentialToDelete = nil } }
            ), titleVisibility: .visible) {
                Button("حذف نهائياً", role: .destructive) {
                    guard let credentialToDelete else { return }
                    do {
                        try store.deleteCredential(credentialToDelete)
                    } catch {
                        errorMessage = error.localizedDescription
                    }
                    self.credentialToDelete = nil
                }
                Button("إلغاء", role: .cancel) { credentialToDelete = nil }
            }
        }
    }

    private var importPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("استيراد من SideStore")
                .font(.headline)
            Text("من SideStore شارك ملف P12 أو احفظه في تطبيق «الملفات»، ثم اختره من هنا. استيراد ملف التعريف يتم بالطريقة نفسها.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 10) {
                Button {
                    isP12ImporterPresented = true
                } label: {
                    Label("استيراد P12", systemImage: "key.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.cyan)

                Button {
                    isProfileImporterPresented = true
                } label: {
                    Label("ملف التعريف", systemImage: "doc.badge.plus")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
        }
        .padding(16)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18))
        .padding(.horizontal, 16)
        .padding(.top, 12)
    }

    private func handleP12Selection(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let selectedURL = urls.first else { return }
            do {
                let stagedURL = try store.stageP12(from: selectedURL)
                pendingP12 = PendingP12(stagedURL: stagedURL, originalName: selectedURL.lastPathComponent)
            } catch {
                errorMessage = error.localizedDescription
            }
        case .failure(let error):
            errorMessage = error.localizedDescription
        }
    }

    private func handleProfileSelection(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            do {
                try store.importProvisioningProfiles(from: urls)
                if !urls.isEmpty { statusMessage = "تم حفظ ملفات التعريف المحددة." }
            } catch {
                errorMessage = error.localizedDescription
            }
        case .failure(let error):
            errorMessage = error.localizedDescription
        }
    }
}

private struct P12PasswordSheet: View {
    let fileName: String
    let onImport: (String) -> String?
    let onCancel: () -> Void
    @State private var password = ""
    @State private var isPasswordVisible = false
    @State private var inlineError: String?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("ملف الشهادة") {
                    Label(fileName, systemImage: "key.fill")
                        .lineLimit(2)
                }
                Section("كلمة المرور") {
                    Group {
                        if isPasswordVisible {
                            TextField("أدخل كلمة مرور P12", text: $password)
                        } else {
                            SecureField("أدخل كلمة مرور P12", text: $password)
                        }
                    }
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    Toggle("إظهار كلمة المرور", isOn: $isPasswordVisible)
                }
                Section {
                    Text("سيتم التحقق من ملف P12، وحفظ كلمة المرور في سلسلة مفاتيح iOS. لن تظهر كلمة المرور في قائمة الملفات.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    if let inlineError {
                        Text(inlineError)
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("استيراد الشهادة")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("إلغاء", action: onCancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("تحقق واستيراد") {
                        if let error = onImport(password) {
                            inlineError = error
                        } else {
                            dismiss()
                        }
                    }
                }
            }
        }
    }
}

private struct CredentialRow: View {
    let item: CredentialItem

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: item.kind == .pkcs12 ? "key.fill" : "doc.text.fill")
                .font(.title3)
                .foregroundStyle(.cyan)
                .frame(width: 44, height: 44)
                .background(Color.cyan.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 4) {
                Text(item.originalName)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                Text(item.subject ?? item.kind.title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                HStack(spacing: 6) {
                    Text(item.kind.title)
                    if item.isPasswordStored {
                        Text("· كلمة المرور محفوظة بأمان")
                    }
                }
                .font(.caption2)
                .foregroundStyle(.green)
            }
        }
        .padding(.vertical, 4)
    }
}
