import SwiftUI
import UserNotifications

@main
struct PersonalSecurityMonitorApp: App {
    var body: some Scene {
        WindowGroup {
            DashboardView()
                .preferredColorScheme(.dark)
        }
    }
}

enum CheckStatus: String, CaseIterable, Codable {
    case notChecked = "Not checked"
    case secure = "Secure"
    case needsAttention = "Needs attention"

    var color: Color {
        switch self {
        case .notChecked: return .gray
        case .secure: return .green
        case .needsAttention: return .orange
        }
    }
}

struct SecurityCheck: Identifiable, Codable {
    var id: String
    var title: String
    var detail: String
    var status: CheckStatus
    var instructions: String
}

@MainActor
final class SecurityStore: ObservableObject {
    @Published var checks: [SecurityCheck] = [
        .init(id: "email", title: "Email accounts", detail: "Review account security and breach alerts.", status: .notChecked,
              instructions: "Open your email provider's Security page. Review recent sign-ins, recovery details, two-step verification, and any security alerts. This starter app does not access your inbox or email password."),
        .init(id: "passwords", title: "Password security", detail: "Review weak, reused, or compromised passwords.", status: .notChecked,
              instructions: "Open Apple's Passwords app → Security. Review any security recommendations. Never type or paste passwords into this app."),
        .init(id: "whatsapp", title: "WhatsApp account", detail: "Check linked devices and two-step verification.", status: .notChecked,
              instructions: "Open WhatsApp → Settings → Linked Devices. Log out any device you do not recognize. Then go to Settings → Account → Two-step verification and enable it. This app cannot read WhatsApp messages or inspect WhatsApp activity."),
        .init(id: "iphone", title: "iPhone privacy", detail: "Review iOS updates, permissions, and Apple Account devices.", status: .notChecked,
              instructions: "Review Settings → General → Software Update; Settings → Privacy & Security; and Settings → your name to inspect devices signed in to your Apple Account. Consider using Safety Check if you need to review sharing."),
        .init(id: "darkweb", title: "Dark web exposure", detail: "Check whether your email appears in known breach records.", status: .notChecked,
              instructions: "Use a reputable breach-notification service such as Have I Been Pwned and search only your own email address. This starter app does not connect to breach databases yet and does not claim to monitor the dark web continuously.")
    ]

    private let storageKey = "PersonalSecurityMonitor.checks.v1"

    init() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let saved = try? JSONDecoder().decode([SecurityCheck].self, from: data) {
            checks = saved
        }
    }

    func update(_ check: SecurityCheck, to status: CheckStatus) {
        guard let index = checks.firstIndex(where: { $0.id == check.id }) else { return }
        checks[index].status = status
        if let data = try? JSONEncoder().encode(checks) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
        if status == .needsAttention {
            notify(title: "\(check.title): action needed", body: "Open Secure Guard and review the recommended steps.")
        }
    }

    func notify(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let request = UNNotificationRequest(identifier: UUID().uuidString,
                                            content: content,
                                            trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
}

struct DashboardView: View {
    @StateObject private var store = SecurityStore()
    @State private var selected: SecurityCheck?
    @State private var notificationPermission = false

    private var secureCount: Int { store.checks.filter { $0.status == .secure }.count }
    private var attentionCount: Int { store.checks.filter { $0.status == .needsAttention }.count }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    overview
                    if attentionCount > 0 {
                        Label("\(attentionCount) item(s) need your attention. Review the checks below.", systemImage: "exclamationmark.shield.fill")
                            .font(.subheadline)
                            .foregroundStyle(.orange)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
                    }
                    Text("SECURITY CHECKS")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                    ForEach(store.checks) { check in
                        Button { selected = check } label: {
                            CheckCard(check: check)
                        }
                        .buttonStyle(.plain)
                    }
                    privacyNote
                }
                .padding()
            }
            .background(Color(red: 0.035, green: 0.055, blue: 0.085))
            .navigationBarHidden(true)
            .sheet(item: $selected) { check in
                CheckDetailView(check: check) { status in
                    store.update(check, to: status)
                }
                .presentationDetents([.medium, .large])
            }
            .task {
                let granted = try? await UNUserNotificationCenter.current()
                    .requestAuthorization(options: [.alert, .sound, .badge])
                notificationPermission = granted ?? false
            }
        }
    }

    private var header: some View {
        HStack(alignment: .center) {
            Image(systemName: "shield.lefthalf.filled")
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(.green)
            VStack(alignment: .leading, spacing: 3) {
                Text("SECURE GUARD")
                    .font(.caption.weight(.bold))
                    .tracking(1.5)
                    .foregroundStyle(.green)
                Text("Personal Security")
                    .font(.title2.bold())
            }
            Spacer()
            Image(systemName: "lock.fill")
                .foregroundStyle(.secondary)
        }
        .padding(.top, 12)
    }

    private var overview: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Your security overview")
                .font(.headline)
            HStack(spacing: 10) {
                MetricTile(number: "\(secureCount)", label: "Secure", tint: .green)
                MetricTile(number: "\(attentionCount)", label: "Attention", tint: .orange)
                MetricTile(number: "\(store.checks.count - secureCount - attentionCount)", label: "Unchecked", tint: .gray)
            }
            Text("Complete each check to keep this dashboard up to date.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18))
    }

    private var privacyNote: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Privacy by design", systemImage: "hand.raised.fill")
                .font(.headline)
                .foregroundStyle(.green)
            Text("Your check statuses are saved on this iPhone. This app never asks for or stores email passwords, Apple Account passwords, WhatsApp verification codes, or message contents.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Text("This first version is a local security checklist. It does not yet perform background breach monitoring or inspect other apps.")
                .font(.footnote.weight(.medium))
                .foregroundStyle(.secondary)
        }
        .padding(15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 16))
        .padding(.top, 4)
    }
}

struct MetricTile: View {
    let number: String
    let label: String
    let tint: Color
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(number).font(.title.bold()).foregroundStyle(tint)
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.black.opacity(0.18), in: RoundedRectangle(cornerRadius: 12))
    }
}

struct CheckCard: View {
    let check: SecurityCheck
    var body: some View {
        HStack(spacing: 13) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(.white)
                .frame(width: 42, height: 42)
                .background(Color.blue.opacity(0.25), in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 4) {
                Text(check.title).font(.headline).foregroundStyle(.primary)
                Text(check.detail).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                Text(check.status.rawValue.uppercased())
                    .font(.system(size: 10, weight: .bold))
                    .tracking(0.7)
                    .foregroundStyle(check.status.color)
                    .padding(.top, 2)
            }
            Spacer()
            Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(.tertiary)
        }
        .padding(13)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 15))
    }

    private var icon: String {
        switch check.id {
        case "email": return "envelope.badge.shield.half.filled"
        case "passwords": return "key.fill"
        case "whatsapp": return "message.fill"
        case "iphone": return "iphone.gen3"
        default: return "globe.americas.fill"
        }
    }
}

struct CheckDetailView: View {
    let check: SecurityCheck
    let onUpdate: (CheckStatus) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                Label(check.title, systemImage: "shield.checkered")
                    .font(.title2.bold())
                Text(check.instructions)
                    .font(.body)
                    .foregroundStyle(.secondary)
                Text("After you complete the steps, update the status:")
                    .font(.subheadline.weight(.semibold))
                Button {
                    onUpdate(.secure)
                    dismiss()
                } label: {
                    Label("Mark as secure", systemImage: "checkmark.shield.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)
                Button {
                    onUpdate(.needsAttention)
                    dismiss()
                } label: {
                    Label("Needs attention", systemImage: "exclamationmark.triangle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(.orange)
                Button {
                    onUpdate(.notChecked)
                    dismiss()
                } label: {
                    Text("Reset to not checked")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderless)
                Spacer(minLength: 0)
            }
            .padding(22)
            .navigationTitle("Check details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
