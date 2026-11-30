import Foundation

let chinaCalendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Asia/Shanghai") ?? .gmt
    calendar.locale = Locale(identifier: "zh_CN")
    calendar.firstWeekday = 2
    return calendar
}()

enum ChinaDate {
    static let weekdays = ["一", "二", "三", "四", "五", "六", "日"]
    static let day = format("M月d日 EEEE")
    static let full = format("yyyy年M月d日")
    static let month = format("yyyy年M月")
    static let time = format("HH:mm")
    static let short = format("M月d日")
    static let key = format("yyyy-MM-dd")

    private static func format(_ pattern: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.calendar = chinaCalendar
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.timeZone = chinaCalendar.timeZone
        formatter.dateFormat = pattern
        return formatter
    }

    static func weekday(_ date: Date) -> String {
        weekdays[(chinaCalendar.component(.weekday, from: date) + 5) % 7]
    }
}

enum CustomDateKind: String, CaseIterable, Identifiable, Codable {
    case holiday = "自定义放假"
    case workday = "自定义补班"

    var id: Self { self }
    var label: String { self == .holiday ? "放假" : "补班" }
    var mark: String { self == .holiday ? "休" : "班" }
    var icon: String { self == .holiday ? "moon.zzz" : "briefcase" }
}

struct CustomDateItem: Identifiable, Hashable, Codable {
    var id = UUID()
    var date: Date
    var kind: CustomDateKind
}

struct AlarmModel: Identifiable, Hashable, Codable {
    enum RepeatMode: String, CaseIterable, Identifiable, Codable {
        case fiveDaysTiaoxiu = "5天 + 智能调休"
        case fiveHalfDaysTiaoxiu = "5.5天 + 智能调休"
        case sixDaysTiaoxiu = "6天 + 智能调休"
        case everyday = "每天"

        var id: Self { self }

        var label: String {
            switch self {
            case .fiveDaysTiaoxiu: "双休 · 5 天"
            case .fiveHalfDaysTiaoxiu: "周六半天 · 5.5 天"
            case .sixDaysTiaoxiu: "单休 · 6 天"
            case .everyday: "每天 · 智能调休"
            }
        }

        var detail: String {
            switch self {
            case .fiveDaysTiaoxiu: "周一至周五，跟随调休"
            case .fiveHalfDaysTiaoxiu: "周一至周六，周六半天也响铃"
            case .sixDaysTiaoxiu: "周一至周六，跟随调休"
            case .everyday: "周一至周日，跟随调休"
            }
        }
    }

    enum Sound: String, CaseIterable, Identifiable {
        case morning = "晨光"
        case system = "系统提示音"
        case silent = "静音"

        var id: Self { self }

        var detail: String {
            switch self {
            case .morning: "内置 29 秒铃声"
            case .system: "使用 iOS 通知提示音"
            case .silent: "仅显示通知"
            }
        }
    }

    var id = UUID()
    var hour = 6
    var minute = 55
    var isEnabled = true
    var repeatMode: RepeatMode = .fiveHalfDaysTiaoxiu
    var title = "起床闹钟"
    var snoozeEnabled = true
    var snoozeDuration = 9
    var soundName = Sound.morning.rawValue
    var sound: Sound { Sound(rawValue: soundName) ?? .morning }
    var displayTime: String { String(format: "%02d:%02d", hour, minute) }

    enum CodingKeys: String, CodingKey {
        case id, hour, minute, isEnabled, repeatMode, title, snoozeEnabled, snoozeDuration, soundName
    }

    init() {}

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(UUID.self, forKey: .id)
        hour = min(23, max(0, try values.decode(Int.self, forKey: .hour)))
        minute = min(59, max(0, try values.decode(Int.self, forKey: .minute)))
        isEnabled = try values.decode(Bool.self, forKey: .isEnabled)
        repeatMode = try values.decode(RepeatMode.self, forKey: .repeatMode)
        title = try values.decodeIfPresent(String.self, forKey: .title) ?? "起床闹钟"
        snoozeEnabled = try values.decodeIfPresent(Bool.self, forKey: .snoozeEnabled) ?? true
        snoozeDuration = min(30, max(1, try values.decodeIfPresent(Int.self, forKey: .snoozeDuration) ?? 9))
        soundName = try values.decodeIfPresent(String.self, forKey: .soundName) ?? Sound.morning.rawValue
    }
}
