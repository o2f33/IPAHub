import SwiftUI
import UniformTypeIdentifiers

struct ApplicationsView: View {
    @EnvironmentObject private var store: AppStore
    @State private var isImporterPresented = false
    @State private var errorMessage: String?
    @State private var itemToDelete: LibraryItem?

    private var ipaType: UTType {
        UTType(filenameExtension: "ipa") ?? .data
    }

    var body: some View {
        NavigationStack {
            Group {
                if store.applications.isEmpty {
                    VStack(spacing: 14) {
                        Image(systemName: "square.stack.3d.up")
                            .font(.system(size: 42))
                            .foregroundStyle(.cyan)
                        Text("مكتبة التطبيقات فارغة")
                            .font(.headline)
                        Text("استورد ملفات IPA لتظهر هنا وتبقى محفوظة داخل التطبيق.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                        Button("استيراد ملفات IPA") { isImporterPresented = true }
                            .buttonStyle(.borderedProminent)
                            .tint(.cyan)
                    }
                    .padding(32)
                } else {
                    List {
                        Section {
                            ForEach(store.applications) { item in
                                ApplicationRow(item: item, url: store.applicationURL(for: item))
                                    .swipeActions(edge: .trailing) {
                                        Button(role: .destructive) {
                                            itemToDelete = item
                                        } label: {
                                            Label("حذف", systemImage: "trash")
                                        }
                                    }
                            }
                        } header: {
                            Text("\(store.applications.count) ملف محفوظ")
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .background(Color.black)
            .navigationTitle("التطبيقات")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        isImporterPresented = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("استيراد ملفات IPA")
                }
            }
            .fileImporter(
                isPresented: $isImporterPresented,
                allowedContentTypes: [ipaType],
                allowsMultipleSelection: true,
                onCompletion: handleImport
            )
            .alert("تعذر إكمال العملية", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("حسناً", role: .cancel) { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "حدث خطأ غير معروف.")
            }
            .confirmationDialog("حذف الملف؟", isPresented: Binding(
                get: { itemToDelete != nil },
                set: { if !$0 { itemToDelete = nil } }
            ), titleVisibility: .visible) {
                Button("حذف نهائياً", role: .destructive) {
                    guard let itemToDelete else { return }
                    do {
                        try store.deleteApplication(itemToDelete)
                    } catch {
                        errorMessage = error.localizedDescription
                    }
                    self.itemToDelete = nil
                }
                Button("إلغاء", role: .cancel) { itemToDelete = nil }
            }
        }
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            do {
                try store.importIPAs(from: urls)
            } catch {
                errorMessage = error.localizedDescription
            }
        case .failure(let error):
            errorMessage = error.localizedDescription
        }
    }
}

private struct ApplicationRow: View {
    let item: LibraryItem
    let url: URL

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "app.dashed")
                .font(.title2)
                .foregroundStyle(.cyan)
                .frame(width: 46, height: 46)
                .background(Color.cyan.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 5) {
                Text(item.originalName)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                Text("\(ByteCountFormatter.string(fromByteCount: item.fileSize, countStyle: .file)) · \(item.importedAt.formatted(date: .numeric, time: .shortened))")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            ShareLink(item: url) {
                Image(systemName: "square.and.arrow.up")
                    .font(.body)
                    .foregroundStyle(.cyan)
            }
            .accessibilityLabel("تصدير ملف IPA")
        }
        .padding(.vertical, 4)
    }
}
