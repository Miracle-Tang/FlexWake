import SwiftUI

struct OfficialRulesView: View {
    @Environment(\.wake) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var year = HolidayCalendar.years.last ?? 2027

    var body: some View {
        NavigationStack {
            WakePage {
                VStack(alignment: .leading, spacing: 7) {
                    SectionHeading(title: "内置调休表")
                    Text("国务院办公厅公布的放假和补班日期。")
                        .font(.subheadline).foregroundStyle(palette.muted)
                    Picker("年份", selection: $year) {
                        ForEach(HolidayCalendar.years, id: \.self) { year in
                            Text(String(year)).tag(year)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(minHeight: 44)
                }
                .wakeCard()

                VStack(spacing: 10) {
                    ForEach(HolidayCalendar.shared.periods.filter { $0.year == year }) { period in
                        periodRow(period)
                    }
                }
            }
            .navigationTitle("官方节假日")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("完成") { dismiss() } }
            }
        }
    }

    private func periodRow(_ period: HolidayPeriod) -> some View {
        HStack(alignment: .top, spacing: 11) {
            WakeIcon(systemName: "moon.zzz", foreground: palette.rest, background: palette.restSoft)
            VStack(alignment: .leading, spacing: 5) {
                Text(period.name).font(.headline)
                Text(holidayDates(period)).font(.subheadline).foregroundStyle(palette.muted)
                if !period.makeup.isEmpty {
                    Label(period.makeup.map { ChinaDate.short.string(from: $0) }.joined(separator: "、"),
                          systemImage: "briefcase")
                        .font(.footnote)
                        .foregroundStyle(palette.positive)
                        .accessibilityLabel("补班：\(period.makeup.map { ChinaDate.short.string(from: $0) }.joined(separator: "、"))")
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .wakeCard(padding: 13)
        .accessibilityElement(children: .combine)
    }

    private func holidayDates(_ period: HolidayPeriod) -> String {
        let first = ChinaDate.short.string(from: period.start)
        return period.start == period.end ? first : "\(first) – \(ChinaDate.short.string(from: period.end))"
    }
}
