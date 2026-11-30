import SwiftUI

struct DashboardView: View {
    @Environment(\.wake) private var palette
    let store: AlarmStore
    let notifications: AlarmNotifications
    let onAdd: () -> Void
    let onEdit: (AlarmModel) -> Void
    let onPermission: () -> Void
    let onDay: (Date) -> Void

    var body: some View {
        TimelineView(.everyMinute) { context in
            let schedule = AlarmSchedule(customDates: store.customDates)
            let now = context.date
            let occurrences = schedule.occurrences(for: store.alarms, after: now)
            let snoozes = notifications.snoozed.filter { $0.date > now }
            let next = (Array(occurrences.prefix(1)) + snoozes).min { AlarmOccurrence.precedes($0, $1) }

            WakePage {
                WakeHeader(title: "闹钟", subtitle: ChinaDate.day.string(from: now)) {
                    WakeIconButton(title: "添加闹钟", systemName: "plus",
                                   foreground: palette.dark ? WakePalette.ink : .white,
                                   background: palette.accent, size: 50, action: onAdd)
                        .accessibilityIdentifier("alarm.add")
                }
                nextCard(next, now: now)
                WeekStrip(now: now, schedule: schedule, occurrences: occurrences + snoozes, onDay: onDay)
                if notifications.permission != .enabled && notifications.permission != .unknown {
                    permissionCard
                }
                alarmList
            }
        }
    }

    private func nextCard(_ next: AlarmOccurrence?, now: Date) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("下一次响铃", systemImage: "bell")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(WakePalette.peach)
            if let next {
                Text(ChinaDate.time.string(from: next.date))
                    .font(.system(.largeTitle, design: .rounded).weight(.medium))
                    .monospacedDigit()
                    .dynamicTypeSize(.xxLarge ... .accessibility5)
                    .foregroundStyle(.white)
                    .accessibilityIdentifier("alarm.nextTime")
                Text(subtitle(for: next))
                    .font(.subheadline)
                    .lineLimit(2)
                    .foregroundStyle(.white)
                Label(status(for: next, now: now),
                      systemImage: notifications.scheduledIDs.contains(next.id) ? "checkmark.circle" : "clock")
                    .font(.footnote)
                    .foregroundStyle(WakePalette.mutedLavender)
            } else {
                Text(store.alarms.isEmpty ? "添加第一个闹钟" : store.alarms.contains(where: \.isEnabled) ? "近期没有响铃" : "闹钟已暂停")
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                Text(store.alarms.isEmpty ? "设置时间和作息，先看看哪天会响。" : "查看日历，核对作息和调休。")
                    .font(.subheadline)
                    .foregroundStyle(WakePalette.mutedLavender)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 136, alignment: .leading)
        .padding(22)
        .background {
            GeometryReader { proxy in
                SunHorizon()
                    .frame(width: proxy.size.width * 0.49, height: proxy.size.height * 0.85)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
            }
            .opacity(next == nil ? 0.47 : 0.90)
            .background(WakePalette.ink)
        }
        .clipShape(RoundedRectangle(cornerRadius: 26))
        .accessibilityElement(children: .combine)
    }

    private func subtitle(for next: AlarmOccurrence) -> String {
        let label = "\(ChinaDate.day.string(from: next.date)) · \(next.alarm.title)"
        return next.requestID == nil ? label : "\(label) · \(next.reason)"
    }

    private func status(for next: AlarmOccurrence, now: Date) -> String {
        if notifications.isRefreshing { return "正在核对系统排程" }
        guard notifications.scheduledIDs.contains(next.id) else { return "预计 · 尚未安排通知" }
        let minutes = max(1, Int(ceil(next.date.timeIntervalSince(now) / 60)))
        let duration: String
        if minutes >= 1_440 {
            duration = "\(minutes / 1_440) 天 \(minutes / 60 % 24) 小时"
        } else if minutes >= 60 {
            duration = "\(minutes / 60) 小时 \(minutes % 60) 分钟"
        } else {
            duration = "\(minutes) 分钟"
        }
        return "已安排 · 还有 \(duration)"
    }

    private var permissionCard: some View {
        Button(action: onPermission) {
            HStack(spacing: 12) {
                WakeIcon(systemName: "bell.badge", foreground: palette.rest, background: palette.restSoft)
                VStack(alignment: .leading, spacing: 4) {
                    Text(notifications.permission.title).font(.subheadline.bold())
                    Text("允许提醒和声音，才能按计划唤醒。")
                        .font(.footnote).foregroundStyle(palette.muted)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.footnote).foregroundStyle(palette.muted)
                    .accessibilityHidden(true)
            }
            .wakeCard(padding: 12)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("notifications.permission")
    }

    private var alarmList: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeading(title: "我的闹钟", detail: store.alarms.isEmpty ? nil : "\(store.alarms.filter(\.isEnabled).count) 个开启")
            if store.alarms.isEmpty {
                Button(action: onAdd) {
                    Label("添加闹钟", systemImage: "plus")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(WakePrimaryStyle())
            } else {
                ForEach(store.alarms) { alarm in
                    alarmRow(alarm)
                }
            }
        }
    }

    private func alarmRow(_ alarm: AlarmModel) -> some View {
        HStack(spacing: 10) {
            Button {
                onEdit(alarm)
            } label: {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) {
                        timeLabel(alarm)
                        Rectangle().fill(palette.line).frame(width: 1, height: 32).accessibilityHidden(true)
                        alarmLabel(alarm)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        timeLabel(alarm)
                        alarmLabel(alarm)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("编辑\(alarm.title)，\(alarm.displayTime)，\(alarm.repeatMode.label)")
            .accessibilityIdentifier("alarm.edit")

            Toggle(alarm.title, isOn: Binding(
                get: { store.alarms.first(where: { $0.id == alarm.id })?.isEnabled ?? false },
                set: { store.setEnabled($0, for: alarm.id) }
            ))
            .labelsHidden()
            .toggleStyle(.switch)
            .frame(minHeight: 44)
            .accessibilityIdentifier("alarm.toggle")
        }
        .wakeCard(padding: 13)
    }

    private func timeLabel(_ alarm: AlarmModel) -> some View {
        Text(alarm.displayTime)
            .font(.system(.title, design: .rounded).weight(.medium))
            .monospacedDigit()
            .foregroundStyle(alarm.isEnabled ? palette.text : palette.muted)
            .fixedSize()
    }

    private func alarmLabel(_ alarm: AlarmModel) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(alarm.title).font(.subheadline.bold()).lineLimit(1)
            Text(alarm.repeatMode.label).font(.footnote).foregroundStyle(palette.muted).lineLimit(1)
        }
    }
}
