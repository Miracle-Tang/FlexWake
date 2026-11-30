import Foundation

struct HolidayPeriod: Identifiable {
    let name: String
    let start: Date
    let end: Date
    let makeup: [Date]
    var id: Date { start }
    var year: Int { chinaCalendar.component(.year, from: start) }
}

struct ScheduleDay {
    let kind: CustomDateKind
    let name: String
    let isCustom: Bool
}

struct HolidayCalendar {
    static let shared = HolidayCalendar()
    static let years = [2026, 2027]

    // 国办发明电〔2025〕7号、〔2026〕10号。
    let periods: [HolidayPeriod] = [
        HolidayCalendar.period("元旦", "2026-01-01", "2026-01-03", ["2026-01-04"]),
        HolidayCalendar.period("春节", "2026-02-15", "2026-02-23", ["2026-02-14", "2026-02-28"]),
        HolidayCalendar.period("清明节", "2026-04-04", "2026-04-06"),
        HolidayCalendar.period("劳动节", "2026-05-01", "2026-05-05", ["2026-05-09"]),
        HolidayCalendar.period("端午节", "2026-06-19", "2026-06-21"),
        HolidayCalendar.period("中秋节", "2026-09-25", "2026-09-27"),
        HolidayCalendar.period("国庆节", "2026-10-01", "2026-10-07", ["2026-09-20", "2026-10-10"]),
        HolidayCalendar.period("元旦", "2027-01-01", "2027-01-03"),
        HolidayCalendar.period("春节", "2027-02-05", "2027-02-13", ["2027-01-31", "2027-02-14"]),
        HolidayCalendar.period("清明节", "2027-04-03", "2027-04-05"),
        HolidayCalendar.period("劳动节", "2027-05-01", "2027-05-05", ["2027-05-08"]),
        HolidayCalendar.period("端午节", "2027-06-09", "2027-06-09"),
        HolidayCalendar.period("中秋节", "2027-09-15", "2027-09-15"),
        HolidayCalendar.period("国庆节", "2027-10-01", "2027-10-07", ["2027-09-26", "2027-10-09"])
    ]

    private let official: [Date: ScheduleDay]

    private init() {
        var days: [Date: ScheduleDay] = [:]
        for period in periods {
            var date = period.start
            while date <= period.end {
                days[date] = ScheduleDay(kind: .holiday, name: period.name, isCustom: false)
                date = chinaCalendar.date(byAdding: .day, value: 1, to: date) ?? .distantFuture
            }
            for date in period.makeup {
                days[date] = ScheduleDay(kind: .workday, name: period.name, isCustom: false)
            }
        }
        official = days
    }

    func day(_ date: Date) -> ScheduleDay? {
        official[chinaCalendar.startOfDay(for: date)]
    }

    private static func period(_ name: String, _ start: String, _ end: String, _ makeup: [String] = []) -> HolidayPeriod {
        func date(_ value: String) -> Date {
            guard let date = ChinaDate.key.date(from: value) else {
                preconditionFailure("Invalid bundled holiday date: \(value)")
            }
            return date
        }
        return HolidayPeriod(name: name, start: date(start), end: date(end), makeup: makeup.map(date))
    }
}

struct AlarmOccurrence: Identifiable {
    let alarm: AlarmModel
    let date: Date
    let reason: String
    var requestID: String? = nil
    var id: String { requestID ?? "alarm.\(alarm.id.uuidString).\(ChinaDate.key.string(from: date))" }

    static func precedes(_ left: Self, _ right: Self) -> Bool {
        if left.date != right.date { return left.date < right.date }
        return left.alarm.id.uuidString < right.alarm.id.uuidString
    }
}

struct AlarmSchedule {
    static let horizon = 45
    static let limit = 60

    private let overrides: [Date: CustomDateItem]

    init(customDates: [CustomDateItem]) {
        overrides = Dictionary(
            customDates.map { (chinaCalendar.startOfDay(for: $0.date), $0) },
            uniquingKeysWith: { first, _ in first }
        )
    }

    func day(_ date: Date) -> ScheduleDay? {
        if let item = overrides[chinaCalendar.startOfDay(for: date)] {
            return ScheduleDay(kind: item.kind, name: item.kind.rawValue, isCustom: true)
        }
        return HolidayCalendar.shared.day(date)
    }

    func decision(for alarm: AlarmModel, on date: Date) -> (rings: Bool, reason: String) {
        guard alarm.isEnabled else { return (false, "闹钟已关闭") }
        if let rule = day(date) {
            let reason = rule.isCustom ? rule.name : "\(rule.name) · \(rule.kind.label)"
            return (rule.kind == .workday, reason)
        }
        let weekday = chinaCalendar.component(.weekday, from: date)
        switch alarm.repeatMode {
        case .everyday: return (true, "按每天作息响铃")
        case .fiveDaysTiaoxiu where weekday == 1 || weekday == 7: return (false, "双休日")
        case .fiveHalfDaysTiaoxiu where weekday == 1, .sixDaysTiaoxiu where weekday == 1: return (false, "周日休息")
        case .fiveHalfDaysTiaoxiu where weekday == 7: return (true, "周六半天")
        default: return (true, "常规工作日")
        }
    }

    func occurrence(for alarm: AlarmModel, on day: Date, after now: Date) -> AlarmOccurrence? {
        let result = decision(for: alarm, on: day)
        guard result.rings,
              let date = chinaCalendar.date(bySettingHour: alarm.hour, minute: alarm.minute, second: 0, of: day),
              date > now else { return nil }
        return AlarmOccurrence(alarm: alarm, date: date, reason: result.reason)
    }

    func occurrences(for alarms: [AlarmModel], after now: Date) -> [AlarmOccurrence] {
        let enabled = alarms.filter(\.isEnabled)
        return (0..<Self.horizon).flatMap { offset -> [AlarmOccurrence] in
            guard let day = chinaCalendar.date(byAdding: .day, value: offset, to: now) else { return [] }
            return enabled.compactMap { occurrence(for: $0, on: day, after: now) }
        }.sorted { AlarmOccurrence.precedes($0, $1) }
    }
}
