import Foundation

@main
struct AlarmScheduleChecks {
    @MainActor
    static func main() throws {
        let calendar = HolidayCalendar.shared
        func day(_ key: String) -> Date {
            guard let date = ChinaDate.key.date(from: key) else { fatalError("Invalid fixture: \(key)") }
            return date
        }
        func expect(_ condition: @autoclosure () -> Bool, _ detail: String) {
            guard condition() else { fatalError(detail) }
        }

        let noOverrides = AlarmSchedule(customDates: [])
        var alarm = AlarmModel()
        let saturday = day("2026-11-28")
        let sunday = day("2026-11-29")
        let monday = day("2026-11-30")

        for mode in AlarmModel.RepeatMode.allCases {
            alarm.repeatMode = mode
            expect(noOverrides.decision(for: alarm, on: monday).rings, "Monday must ring")
            expect(noOverrides.decision(for: alarm, on: saturday).rings == (mode != .fiveDaysTiaoxiu), "Saturday behavior")
            expect(noOverrides.decision(for: alarm, on: sunday).rings == (mode == .everyday), "Sunday behavior")
            expect(!noOverrides.decision(for: alarm, on: day("2027-01-01")).rings, "New Year behavior")
            expect(noOverrides.decision(for: alarm, on: day("2027-01-31")).rings, "Spring Festival Sunday makeup")
        }

        alarm.repeatMode = .fiveDaysTiaoxiu
        expect(calendar.day(day("2026-02-15"))?.kind == .holiday, "2026 Spring Festival start")
        expect(calendar.day(day("2026-02-23"))?.kind == .holiday, "2026 Spring Festival end")
        expect(calendar.day(day("2026-04-06"))?.kind == .holiday, "2026 Qingming")
        expect(calendar.day(day("2026-09-20"))?.kind == .workday, "2026 National Day makeup")
        expect(calendar.day(day("2026-09-25"))?.kind == .holiday, "2026 Mid-Autumn")
        expect(calendar.day(day("2027-02-13"))?.kind == .holiday, "2027 Spring Festival end")
        expect(calendar.day(day("2027-02-14"))?.kind == .workday, "2027 Spring Festival makeup")
        expect(calendar.day(day("2028-01-01")) == nil, "Unknown years are not official holidays")

        let override = AlarmSchedule(customDates: [
            CustomDateItem(date: day("2027-01-01").addingTimeInterval(3600), kind: .workday),
            CustomDateItem(date: day("2027-01-31"), kind: .holiday)
        ])
        expect(override.decision(for: alarm, on: day("2027-01-01")).rings, "Custom workday wins")
        expect(!override.decision(for: alarm, on: day("2027-01-31")).rings, "Custom holiday wins")
        for mode in AlarmModel.RepeatMode.allCases {
            alarm.repeatMode = mode
            alarm.isEnabled = false
            expect(!override.decision(for: alarm, on: day("2027-01-01")).rings, "Disabled alarm never rings")
            alarm.isEnabled = true
        }

        let now = monday.addingTimeInterval(6 * 3600 + 54 * 60)
        alarm.hour = 6
        alarm.minute = 55
        let next = noOverrides.occurrence(for: alarm, on: monday, after: now)
        expect(next?.date == now.addingTimeInterval(60), "Beijing clock")
        expect(noOverrides.occurrence(for: alarm, on: monday, after: now.addingTimeInterval(120)) == nil, "No past occurrences")
        expect(noOverrides.occurrences(for: [alarm], after: now).count == AlarmSchedule.horizon - 3, "Daily schedule horizon skips New Year")

        let multiple = (0..<4).map { index in
            var item = AlarmModel()
            item.hour = index + 7
            item.repeatMode = .everyday
            return item
        }
        let all = noOverrides.occurrences(for: multiple, after: now)
        let limited = Array(all.prefix(AlarmSchedule.limit))
        expect(limited.count == 60 && all.count == 168, "Notification cap")
        expect(zip(limited, limited.dropFirst()).allSatisfy { $0.date <= $1.date }, "Nearest occurrences first")
        expect(Set(limited.map(\.id)).count == limited.count, "Stable unique request IDs")

        let legacy = Data("""
        {"id":"40338636-0568-4FCC-8B6E-303726D2579F","hour":6,"minute":45,"isEnabled":true,"repeatMode":"5天 + 智能调休","vibrationEnabled":false}
        """.utf8)
        let decoded = try JSONDecoder().decode(AlarmModel.self, from: legacy)
        expect(decoded.displayTime == "06:45" && decoded.sound == .morning && decoded.snoozeDuration == 9, "Legacy alarm decoding")
        let encoded = try JSONEncoder().encode(decoded)
        let roundTrip = try JSONDecoder().decode(AlarmModel.self, from: encoded)
        expect(roundTrip == decoded, "Alarm storage round trip")
        print("PASS: workweeks, official rules, overrides, Beijing time, horizon, ordering, cap, legacy data")
    }
}
