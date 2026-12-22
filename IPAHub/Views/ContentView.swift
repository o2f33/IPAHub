import SwiftUI

struct ContentView: View {
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView(
                onOpenApps: { selectedTab = 1 },
                onOpenCredentials: { selectedTab = 2 }
            )
            .tabItem { Label("الرئيسية", systemImage: "square.grid.2x2.fill") }
            .tag(0)

            ApplicationsView()
                .tabItem { Label("التطبيقات", systemImage: "shippingbox.fill") }
                .tag(1)

            CredentialsView()
                .tabItem { Label("الشهادات", systemImage: "checkmark.seal.fill") }
                .tag(2)

            SettingsView()
                .tabItem { Label("الإعدادات", systemImage: "slider.horizontal.3") }
                .tag(3)
        }
        .tint(Color.cyan)
    }
}

struct DashboardView: View {
    @EnvironmentObject private var store: AppStore
    let onOpenApps: () -> Void
    let onOpenCredentials: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    HStack(spacing: 12) {
                        MetricCard(title: "ملفات IPA", value: "\(store.applications.count)", icon: "square.stack.3d.up.fill")
                        MetricCard(title: "ملفات الشهادات", value: "\(store.credentials.count)", icon: "checkmark.seal.fill")
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Text("الوصول السريع")
                            .font(.title3.bold())
                        Button(action: onOpenApps) {
                            QuickActionRow(icon: "plus.app.fill", title: "استيراد ملفات IPA", subtitle: "أضف ملفاً أو مجموعة ملفات إلى مكتبتك")
                        }
                        .buttonStyle(.plain)
                        Button(action: onOpenCredentials) {
                            QuickActionRow(icon: "key.horizontal.fill", title: "إدارة الشهادات", subtitle: "استيراد P12 وملفات التعريف")
                        }
                        .buttonStyle(.plain)
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("تنبيه مهم")
                            .font(.title3.bold())
                        Text("هذه النسخة تدير ملفات IPA وملفات الشهادات داخل التطبيق. توقيع IPA وتثبيت تطبيقات أخرى مباشرةً من داخل تطبيق iOS يحتاجان إلى محرك توقيع وآلية تثبيت منفصلة، وهما غير مفعّلين في هذه النسخة.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.orange.opacity(0.10), in: RoundedRectangle(cornerRadius: 18))
                    .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.orange.opacity(0.25), lineWidth: 1))
                }
                .padding(20)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("مركز IPA")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("مكتبتك في مكان واحد")
                .font(.system(size: 28, weight: .bold, design: .rounded))
            Text("إدارة ملفات التطبيقات والشهادات بسهولة")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 12)
    }
}

private struct MetricCard: View {
    let title: String
    let value: String
    let icon: String

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(.cyan)
            Text(value)
                .font(.system(size: 30, weight: .bold, design: .rounded))
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 18))
    }
}

private struct QuickActionRow: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(.cyan)
                .frame(width: 44, height: 44)
                .background(Color.cyan.opacity(0.12), in: RoundedRectangle(cornerRadius: 13))
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline).foregroundStyle(.primary)
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.left")
                .font(.caption.bold())
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16))
    }
}
