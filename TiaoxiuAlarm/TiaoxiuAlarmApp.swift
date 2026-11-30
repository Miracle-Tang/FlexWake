import SwiftUI

@main
struct TiaoxiuAlarmApp: App {
    @State private var store: AlarmStore
    @State private var notifications: AlarmNotifications

    init() {
        let store = AlarmStore()
        _store = State(initialValue: store)
        _notifications = State(initialValue: AlarmNotifications(store: store))
    }

    var body: some Scene {
        WindowGroup {
            ContentView(store: store, notifications: notifications)
        }
    }
}
