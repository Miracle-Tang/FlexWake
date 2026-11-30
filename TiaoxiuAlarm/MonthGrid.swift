import SwiftUI

struct MonthGrid: View {
    @Environment(\.wake) private var palette
    @Binding var selection: Date
    let today: Date
    let schedule: AlarmSchedule

    private var month: Date { chinaCalendar.dateInterval(of: .month, for: selection)?.start ?? selection }

    var body: some View {
        VStack(spacing: 9) {
            HStack(spacing: 6) {
                monthButton("上个月", icon: "chevron.left", delta: -1)
                Spacer(minLength: 0)
                Text(ChinaDate.month.string(from: month))
                    .font(.title3.bold())
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                monthButton("下个月", icon: "chevron.right", delta: 1)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(minimum: 44), spacing: 0), count: 7), spacing: 4) {
                ForEach(ChinaDate.weekdays, id: \.self) { weekday in
                    Text(weekday)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(palette.muted)
                        .accessibilityHidden(true)
                }
                let count = chinaCalendar.range(of: .day, in: .month, for: month)?.count ?? 0
                let leading = (chinaCalendar.component(.weekday, from: month) + 5) % 7
                ForEach(0..<leading + count, id: \.self) { index in
                    if index < leading {
                        Color.clear.frame(height: 44).accessibilityHidden(true)
                    } else if let date = chinaCalendar.date(byAdding: .day, value: index - leading, to: month) {
                        dayButton(date)
                    }
                }
            }
            HStack(spacing: 15) {
                legend(.holiday)
                legend(.workday)
                Spacer(minLength: 0)
            }
            .padding(.top, 4)
            .padding(.horizontal, 3)
        }
        .wakeCard(padding: 9)
    }

    private func monthButton(_ title: String, icon: String, delta: Int) -> some View {
        WakeIconButton(title: title, systemName: icon, foreground: palette.accent, background: palette.raised) {
            if let date = chinaCalendar.date(byAdding: .month, value: delta, to: month) { selection = date }
        }
    }

    private func dayButton(_ date: Date) -> some View {
        let selected = chinaCalendar.isDate(date, inSameDayAs: selection)
        let current = chinaCalendar.isDate(date, inSameDayAs: today)
        let rule = schedule.day(date)
        return Button {
            selection = date
        } label: {
            VStack(spacing: 2) {
                Text(String(chinaCalendar.component(.day, from: date)))
                    .font(.subheadline.weight(selected || current ? .bold : .medium).monospacedDigit())
                    .foregroundStyle(selected ? palette.accent : palette.text)
                if let rule {
                    Text(rule.kind.mark)
                        .font(.caption2.bold())
                        .foregroundStyle(palette.color(for: rule.kind))
                } else if current {
                    Circle().fill(palette.accent).frame(width: 4, height: 4)
                        .frame(minHeight: 12)
                } else {
                    Color.clear.frame(height: 12)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(selected ? palette.accentSoft : .clear, in: RoundedRectangle(cornerRadius: 11))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(ChinaDate.full.string(from: date))\(rule.map { "，\($0.name)，\($0.kind.label)" } ?? "")")
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("calendar.day.\(ChinaDate.key.string(from: date))")
    }

    private func legend(_ kind: CustomDateKind) -> some View {
        HStack(spacing: 5) {
            Text(kind.mark)
                .font(.caption2.bold())
                .foregroundStyle(palette.color(for: kind))
                .padding(.horizontal, 4)
                .padding(.vertical, 2)
                .background(palette.fill(for: kind), in: RoundedRectangle(cornerRadius: 5))
                .accessibilityHidden(true)
            Text(kind.label).font(.caption).foregroundStyle(palette.muted)
        }
    }
}
