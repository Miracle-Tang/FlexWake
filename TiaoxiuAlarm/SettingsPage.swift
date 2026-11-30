import SwiftUI

struct SettingsPage: View {
    @Environment(\.wake) private var palette
    @State private var showOfficial = false
    let store: AlarmStore
    let notifications: AlarmNotifications
    @Binding var appearance: Int
    let onPermission: () -> Void
    let onEdit: (CustomDateItem?) -> Void

    var body: some View {
        WakePage {
            WakeHeader(title: "设置", subtitle: "通知、调休规则与外观") {
                WakeIcon(systemName: "slider.horizontal.3", foreground: palette.accent, background: palette.accentSoft, size: 48)
            }
            notificationCard
            customCard
            Button {
                showOfficial = true
            } label: {
                row("官方节假日", subtitle: "2026–2027 · 国务院办公厅", icon: "calendar.badge.clock")
                    .wakeCard()
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("settings.official")
            appearanceCard
        }
        .sheet(isPresented: $showOfficial) { OfficialRulesView() }
    }

    private var notificationCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeading(title: "响铃与通知")
            if notifications.permission == .unknown {
                Label(notifications.permission.title, systemImage: "bell.badge")
                    .font(.subheadline)
            } else {
                Button(action: onPermission) {
                    row(notifications.permission.title, subtitle: "管理系统通知权限", icon: "bell.badge")
                }
                .buttonStyle(.plain)
            }
            Divider().overlay(palette.line)
            VStack(alignment: .leading, spacing: 5) {
                if notifications.isRefreshing {
                    Label("正在核对排程", systemImage: "arrow.clockwise")
                } else if let through = notifications.scheduledThrough {
                    Label("已安排 \(notifications.scheduledCount) 条 · 至 \(ChinaDate.short.string(from: through))", systemImage: "checkmark.circle")
                } else {
                    Label("尚无待响铃通知", systemImage: "clock")
                }
                if notifications.hasFailures {
                    Text("部分通知安排失败。")
                    Button("重新核对", action: notifications.refresh)
                        .frame(minHeight: 44)
                }
                Text("最多安排未来 45 天、60 条通知。回到应用时会续排。")
            }
            .font(.footnote)
            .foregroundStyle(palette.muted)
        }
        .wakeCard()
    }

    private var customCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                SectionHeading(title: "自定义日期")
                WakeIconButton(title: "添加自定义日期", systemName: "plus",
                               foreground: palette.accent, background: palette.accentSoft) { onEdit(nil) }
                    .accessibilityIdentifier("settings.override.add")
            }
            if store.customDates.isEmpty {
                Text("临时放假或补班可在这里添加。")
                    .font(.subheadline).foregroundStyle(palette.muted)
            }
            ForEach(store.customDates) { item in
                Divider().overlay(palette.line)
                Button {
                    onEdit(item)
                } label: {
                    row(ChinaDate.full.string(from: item.date), subtitle: item.kind.rawValue,
                        icon: item.kind.icon, kind: item.kind)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("settings.override.edit")
            }
        }
        .wakeCard()
    }

    private var appearanceCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionHeading(title: "外观")
            Picker("外观", selection: $appearance) {
                Text("跟随系统").tag(0)
                Text("浅色").tag(1)
                Text("深色").tag(2)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(minHeight: 44)
        }
        .wakeCard()
    }

    private func row(_ title: String, subtitle: String, icon: String, kind: CustomDateKind? = nil) -> some View {
        HStack(spacing: 11) {
            WakeIcon(systemName: icon, foreground: kind.map { palette.color(for: $0) } ?? palette.accent,
                     background: kind.map { palette.fill(for: $0) } ?? palette.accentSoft)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.subheadline.bold())
                Text(subtitle).font(.footnote).foregroundStyle(palette.muted)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.footnote).foregroundStyle(palette.muted)
                .accessibilityHidden(true)
        }
        .frame(minHeight: 44)
        .contentShape(.rect)
    }
}
