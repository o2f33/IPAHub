import SwiftUI

struct SettingsView: View {
    var body: some View {
        NavigationStack {
            List {
                Section("حول التطبيق") {
                    LabeledContent("اسم التطبيق", value: "مركز IPA")
                    LabeledContent("الإصدار", value: "0.1 — نسخة اختبار")
                    LabeledContent("اللغة", value: "العربية")
                }

                Section("الوظائف الحالية") {
                    Label("استيراد عدة ملفات IPA وحفظها", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Label("التحقق من ملفات P12 وكلمات مرورها", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Label("حفظ كلمات مرور P12 في Keychain", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Label("حفظ ملفات MobileProvision", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                }

                Section("غير متاح في نسخة الاختبار") {
                    Label("توقيع IPA وإعادة توقيعه", systemImage: "hourglass")
                    Label("تثبيت التطبيقات مباشرة من داخل التطبيق", systemImage: "hourglass")
                    Label("تحليل صلاحية ملف التعريف وربطه بالشهادة", systemImage: "hourglass")
                }

                Section {
                    Text("هذه القيود مقصودة وليست أزراراً شكلية: تطبيق iOS عادي لا يملك واجهة عامة لتثبيت تطبيقات أخرى. يلزم تحديد بيئة التثبيت المستهدفة وإضافة مكوّن متوافق معها قبل تفعيل هذه الوظائف.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .navigationTitle("الإعدادات")
        }
    }
}
