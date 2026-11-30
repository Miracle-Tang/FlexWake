import Foundation
import Observation
import UserNotifications

@MainActor
@Observable
final class AlarmNotifications: NSObject, UNUserNotificationCenterDelegate {
    enum Permission {
        case unknown, notDetermined, denied, quiet, enabled

        var title: String {
            switch self {
            case .unknown: "正在读取通知权限"
            case .notDetermined: "开启闹钟通知"
            case .denied: "通知权限已关闭"
            case .quiet: "通知声音或提醒已关闭"
            case .enabled: "通知已开启"
            }
        }
    }

    private(set) var permission: Permission = .unknown
    private(set) var scheduledCount = 0
    private(set) var scheduledThrough: Date?
    private(set) var hasFailures = false
    private(set) var isRefreshing = false
    private(set) var scheduledIDs: Set<String> = []
    private(set) var snoozed: [AlarmOccurrence] = []

    @ObservationIgnored private let center = UNUserNotificationCenter.current()
    @ObservationIgnored private let store: AlarmStore
    @ObservationIgnored private var needsRefresh = false
    @ObservationIgnored private var pendingSnoozes: [UNNotificationRequest] = []
    private static let snoozeAction = "FLEXWAKE_SNOOZE"
    private static let alarmCategory = "FLEXWAKE_ALARM"

    init(store: AlarmStore) {
        self.store = store
        super.init()
        center.delegate = self
        let action = UNNotificationAction(identifier: Self.snoozeAction, title: "稍后提醒", options: [])
        center.setNotificationCategories([
            UNNotificationCategory(identifier: Self.alarmCategory, actions: [action], intentIdentifiers: [])
        ])
    }

    func authorize() async {
        do {
            _ = try await center.requestAuthorization(options: [.alert, .sound])
        } catch {
            hasFailures = true
        }
        refresh()
    }

    func refresh() {
        needsRefresh = true
        guard !isRefreshing else { return }
        isRefreshing = true
        Task {
            while needsRefresh {
                needsRefresh = false
                await reconcile()
            }
            isRefreshing = false
        }
    }

    private func reconcile() async {
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .notDetermined: permission = .notDetermined
        case .denied: permission = .denied
        default:
            permission = settings.soundSetting == .enabled && settings.alertSetting == .enabled ? .enabled : .quiet
        }

        let pending = await center.pendingNotificationRequests()
        let schedule = AlarmSchedule(customDates: store.customDates)
        let now = Date()
        let alarms = store.alarms
        let occurrences = schedule.occurrences(for: alarms, after: now)
        let unrelatedCount = pending.filter { !Self.isManaged($0.identifier) }.count
        let canSchedule = permission == .enabled || permission == .quiet
        let activeSnoozes = (pending + pendingSnoozes).filter { request in
            guard request.identifier.hasPrefix("snooze."),
                  let alarm = currentAlarm(for: request.content),
                  let date = Self.fireDate(request), date > now else { return false }
            let originalTime = request.content.userInfo["originalTime"] as? Double ?? 0
            return schedule.decision(for: alarm, on: Date(timeIntervalSince1970: originalTime)).rings
        }.sorted { (Self.fireDate($0) ?? .distantFuture) < (Self.fireDate($1) ?? .distantFuture) }
        pendingSnoozes.removeAll()

        let uniqueSnoozes = activeSnoozes.reduce(into: [String: UNNotificationRequest]()) {
            $0[$1.identifier] = $1
        }.values.sorted { (Self.fireDate($0) ?? .distantFuture, $0.identifier) < (Self.fireDate($1) ?? .distantFuture, $1.identifier) }
        let capacity = canSchedule ? max(0, AlarmSchedule.limit - unrelatedCount) : 0
        let snoozes = Array(uniqueSnoozes.prefix(capacity))
        let scheduledOccurrences = occurrences.prefix(capacity - snoozes.count)
        let requests = snoozes + scheduledOccurrences.map(makeRequest)
        let existing = Dictionary(uniqueKeysWithValues: pending.map { ($0.identifier, $0) })
        let ids = Set(requests.map(\.identifier))
        let obsolete = pending.map(\.identifier).filter { Self.isManaged($0) && !ids.contains($0) }
        center.removePendingNotificationRequests(withIdentifiers: obsolete)

        var failed = false
        for request in requests {
            if let previous = existing[request.identifier],
               (previous.content.userInfo as NSDictionary).isEqual(to: request.content.userInfo),
               previous.content.body == request.content.body,
               Self.fireDate(previous) == Self.fireDate(request) {
                continue
            }
            do {
                try await center.add(request)
            } catch {
                if existing[request.identifier] != nil {
                    center.removePendingNotificationRequests(withIdentifiers: [request.identifier])
                }
                failed = true
            }
        }

        let accepted = await center.pendingNotificationRequests().filter { ids.contains($0.identifier) }
        scheduledIDs = Set(accepted.map(\.identifier))
        scheduledCount = accepted.count
        scheduledThrough = accepted.compactMap(Self.fireDate).max()
        snoozed = accepted.compactMap { request in
            guard request.identifier.hasPrefix("snooze."), let alarm = currentAlarm(for: request.content),
                  let date = Self.fireDate(request) else { return nil }
            return AlarmOccurrence(alarm: alarm, date: date, reason: "稍后提醒", requestID: request.identifier)
        }
        hasFailures = failed || (canSchedule && accepted.count < requests.count)
    }

    private func makeRequest(_ item: AlarmOccurrence) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = item.alarm.title
        content.body = item.reason
        content.threadIdentifier = item.alarm.id.uuidString
        content.sound = switch item.alarm.sound {
        case .morning: UNNotificationSound(named: UNNotificationSoundName("alarm_ring.wav"))
        case .system: .default
        case .silent: nil
        }
        if item.alarm.snoozeEnabled { content.categoryIdentifier = Self.alarmCategory }
        content.userInfo = [
            "alarmID": item.alarm.id.uuidString,
            "profile": Self.profile(item.alarm),
            "originalTime": item.date.timeIntervalSince1970
        ]
        return Self.request(id: item.id, content: content, date: item.date)
    }

    private func currentAlarm(for content: UNNotificationContent) -> AlarmModel? {
        guard let id = content.userInfo["alarmID"] as? String else { return nil }
        return store.alarms.first {
            $0.id.uuidString == id && $0.isEnabled && Self.profile($0) == content.userInfo["profile"] as? String
        }
    }

    private static func profile(_ alarm: AlarmModel) -> String {
        [alarm.displayTime, alarm.repeatMode.rawValue, alarm.sound.rawValue,
         String(alarm.snoozeEnabled), String(alarm.snoozeDuration), alarm.title].joined(separator: "|")
    }

    private static func request(id: String, content: UNNotificationContent, date: Date) -> UNNotificationRequest {
        var components = chinaCalendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        components.timeZone = chinaCalendar.timeZone
        components.calendar = chinaCalendar
        return UNNotificationRequest(identifier: id, content: content,
                                     trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false))
    }

    private static func fireDate(_ request: UNNotificationRequest) -> Date? {
        (request.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate()
    }

    private static func isManaged(_ id: String) -> Bool {
        if id.hasPrefix("alarm.") || id.hasPrefix("snooze.") { return true }
        // IDs from the previous release started with the UUID and a date suffix.
        return id.count > 36 && UUID(uuidString: String(id.prefix(36))) != nil
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        await refresh()
        return [.banner, .list, .sound]
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            didReceive response: UNNotificationResponse) async {
        let action = response.actionIdentifier
        let request = response.notification.request
        await handleResponse(action, request: request)
    }

    private func handleResponse(_ action: String, request: UNNotificationRequest) {
        guard action == Self.snoozeAction, let alarm = currentAlarm(for: request.content), alarm.snoozeEnabled,
              let content = request.content.mutableCopy() as? UNMutableNotificationContent,
              let originalTime = content.userInfo["originalTime"] as? Double else { return }
        let date = Date().addingTimeInterval(Double(alarm.snoozeDuration) * 60)
        let id = "snooze.\(alarm.id.uuidString).\(Int(originalTime))"
        content.body = "稍后提醒 · \(alarm.snoozeDuration) 分钟"
        pendingSnoozes.append(Self.request(id: id, content: content, date: date))
        refresh()
    }
}
