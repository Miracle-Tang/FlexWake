import SwiftUI

struct CalendarPage: View {
    @Environment(\.wake) private var palette
    @Binding var selectedDate: Date
    let store: AlarmStore
    let notifications: AlarmNotifications
    let onEdit: (Date) -> Void

    var body: some View {
        TimelineView(.everyMinute) { tick in
            let schedule = AlarmSchedule(customDates: store.customDates)
            let year = chinaCalendar.component(.year, from: selectedDate)
            WakePage {
                WakeHeader(title: "调休日历", subtitle: "按日期查看响铃安排") {
                    Button {
                        selectedDate = tick.date
                    } label: {
                        Text("回到今天")
                            .font(.subheadline.bold())
                            .padding(.horizontal, 13)
                            .frame(minHeight: 44)
                            .background(palette.accentSoft, in: RoundedRectangle(cornerRadius: 14))
                            .foregroundStyle(palette.accent)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
                MonthGrid(selection: $selectedDate, today: tick.date, schedule: schedule)
                if !HolidayCalendar.years.contains(year) {
                    Label("\(year) 年暂无内置调休数据，按常规作息和自定义日期计算。", systemImage: "info.circle")
                        .font(.footnote).foregroundStyle(palette.muted)
                }
                dayCard(schedule: schedule, now: tick.date)
            }
        }
    }

    private func dayCard(schedule: AlarmSchedule, now: Date) -> some View {
        let rule = schedule.day(selectedDate)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                WakeIcon(systemName: rule?.kind.icon ?? "calendar",
                         foreground: rule.map { palette.color(for: $0.kind) } ?? palette.accent,
                         background: rule.map { palette.fill(for: $0.kind) } ?? palette.accentSoft)
                VStack(alignment: .leading, spacing: 3) {
                    Text(ChinaDate.day.string(from: selectedDate)).font(.headline)
                    Text(rule.map { $0.isCustom ? $0.name : "\($0.name) · \($0.kind.label)" } ?? "常规作息")
                        .font(.footnote).foregroundStyle(palette.muted)
                }
                Spacer(minLength: 0)
                WakeIconButton(title: rule?.isCustom == true ? "编辑日期" : "自定义日期",
                               systemName: "square.and.pencil", foreground: palette.accent, background: palette.raised) {
                    onEdit(selectedDate)
                }
                .accessibilityIdentifier("calendar.override")
            }
            Divider().overlay(palette.line)
            if store.alarms.isEmpty {
                Text("添加闹钟后，这里会显示当天的响铃结果。")
                    .font(.subheadline).foregroundStyle(palette.muted)
            }
            ForEach(store.alarms) { alarm in
                let result = schedule.decision(for: alarm, on: selectedDate)
                let occurrence = schedule.occurrence(for: alarm, on: selectedDate, after: now)
                let status = disposition(rings: result.rings, occurrence: occurrence, now: now)
                HStack(alignment: .top, spacing: 8) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(alarm.displayTime) · \(alarm.title)").font(.subheadline.bold())
                        Text(result.reason).font(.footnote).foregroundStyle(palette.muted)
                    }
                    Spacer(minLength: 0)
                    Label(status, systemImage: result.rings ? "bell" : "bell.slash")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(result.rings ? palette.accent : palette.muted)
                        .multilineTextAlignment(.trailing)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .wakeCard()
    }

    private func disposition(rings: Bool, occurrence: AlarmOccurrence?, now: Date) -> String {
        if !rings { return "不响铃" }
        if chinaCalendar.startOfDay(for: selectedDate) < chinaCalendar.startOfDay(for: now) { return "规则为响铃" }
        guard let occurrence else { return "时间已过" }
        return notifications.scheduledIDs.contains(occurrence.id) ? "已安排" : "预计响铃"
    }
}
