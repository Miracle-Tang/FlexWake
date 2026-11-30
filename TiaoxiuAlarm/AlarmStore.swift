import Foundation
import Observation

@MainActor
@Observable
final class AlarmStore {
    private(set) var alarms: [AlarmModel]
    private(set) var customDates: [CustomDateItem]
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        alarms = Self.load("alarm_store_v1", from: defaults) ?? []
        customDates = Self.load("custom_dates_store_v1", from: defaults) ?? []
    }

    func save(_ alarm: AlarmModel) {
        alarms.removeAll { $0.id == alarm.id }
        alarms.append(alarm)
        alarms.sort { ($0.hour, $0.minute, $0.id.uuidString) < ($1.hour, $1.minute, $1.id.uuidString) }
        persist(alarms, as: "alarm_store_v1")
    }

    func setEnabled(_ enabled: Bool, for id: UUID) {
        guard var alarm = alarms.first(where: { $0.id == id }), alarm.isEnabled != enabled else { return }
        alarm.isEnabled = enabled
        save(alarm)
    }

    func deleteAlarm(_ id: UUID) {
        alarms.removeAll { $0.id == id }
        persist(alarms, as: "alarm_store_v1")
    }

    func saveDate(_ date: Date, kind: CustomDateKind, editing id: UUID?) {
        let day = chinaCalendar.startOfDay(for: date)
        let existing = customDates.first { chinaCalendar.isDate($0.date, inSameDayAs: day) }
        customDates.removeAll { $0.id == id || chinaCalendar.isDate($0.date, inSameDayAs: day) }
        customDates.append(CustomDateItem(id: id ?? existing?.id ?? UUID(), date: day, kind: kind))
        customDates.sort { $0.date < $1.date }
        persist(customDates, as: "custom_dates_store_v1")
    }

    func deleteDate(_ id: UUID) {
        customDates.removeAll { $0.id == id }
        persist(customDates, as: "custom_dates_store_v1")
    }

    private static func load<T: Decodable>(_ key: String, from defaults: UserDefaults) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    private func persist<T: Encodable>(_ value: T, as key: String) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        defaults.set(data, forKey: key)
    }
}
