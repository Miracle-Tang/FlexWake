import SwiftUI

struct WeekStrip: View {
    @Environment(\.wake) private var palette
    let now: Date
    let schedule: AlarmSchedule
    let occurrences: [AlarmOccurrence]
    let onDay: (Date) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeading(title: "未来 7 天", detail: "北京时间")
            ViewThatFits(in: .horizontal) {
                days
                ScrollView(.horizontal) { days }
                    .scrollIndicators(.hidden)
            }
        }
        .wakeCard(padding: 12)
    }

    private var days: some View {
        HStack(spacing: 0) {
            ForEach(0..<7) { offset in
                if let day = chinaCalendar.date(byAdding: .day, value: offset, to: now) {
                    let rings = occurrences.contains { chinaCalendar.isDate($0.date, inSameDayAs: day) }
                    let rule = schedule.day(day)
                    Button {
                        onDay(day)
                    } label: {
                        VStack(spacing: 5) {
                            Text(offset == 0 ? "今" : ChinaDate.weekday(day))
                                .font(.caption.weight(.medium))
                                .foregroundStyle(offset == 0 ? palette.accent : palette.muted)
                            Text(String(chinaCalendar.component(.day, from: day)))
                                .font(.subheadline.weight(.semibold).monospacedDigit())
                            HStack(spacing: 3) {
                                Image(systemName: rings ? "bell.fill" : "bell.slash")
                                    .foregroundStyle(rings ? palette.accent : palette.muted)
                                if let rule {
                                    Text(rule.kind.mark)
                                        .foregroundStyle(palette.color(for: rule.kind))
                                }
                            }
                            .font(.caption2.weight(.semibold))
                            .frame(minHeight: 14)
                        }
                        .frame(minWidth: 44, maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(offset == 0 ? palette.accentSoft : .clear, in: RoundedRectangle(cornerRadius: 12))
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel([ChinaDate.day.string(from: day), rule?.name, rings ? "有预计响铃" : "无预计响铃"].compactMap { $0 }.joined(separator: "，"))
                }
            }
        }
    }
}
