import SwiftUI
#if os(iOS)
import UIKit
#endif

struct ContentView: View {
    let store: AlarmStore
    let notifications: AlarmNotifications
    @State private var tab: MainTab = .alarms
    @State private var selectedDate = Date()
    @State private var alarmEditor: AlarmEditorRoute?
    @State private var dateEditor: DateEditorRoute?
    @AppStorage("hasSeenWelcome") private var hasSeenWelcome = false
    @AppStorage("appearanceMode") private var appearanceMode = 0
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL

    var body: some View {
        Group {
            if hasSeenWelcome {
                main
            } else {
                WelcomeView { hasSeenWelcome = true }
            }
        }
        .sheet(item: $alarmEditor) { route in
            AlarmEditorView(route: route, onSave: store.save, onDelete: store.deleteAlarm)
        }
        .sheet(item: $dateEditor) { route in
            DateEditorView(route: route, existing: store.customDates, onSave: store.saveDate, onDelete: store.deleteDate)
        }
        .environment(\.wake, palette)
        .tint(palette.accent)
        .preferredColorScheme(appearanceMode == 1 ? .light : appearanceMode == 2 ? .dark : nil)
        .task { if hasSeenWelcome { notifications.refresh() } }
        .onChange(of: hasSeenWelcome) { if hasSeenWelcome { notifications.refresh() } }
        .onChange(of: scenePhase) { if scenePhase == .active, hasSeenWelcome { notifications.refresh() } }
        .onChange(of: store.alarms) { notifications.refresh() }
        .onChange(of: store.customDates) { notifications.refresh() }
    }

    private var palette: WakePalette {
        WakePalette(dark: appearanceMode == 2 || appearanceMode == 0 && colorScheme == .dark)
    }

    private var main: some View {
        MainTabs(selection: $tab) {
            switch tab {
            case .alarms:
                DashboardView(store: store, notifications: notifications, onAdd: { alarmEditor = .new },
                              onEdit: { alarmEditor = .edit($0) }, onPermission: handlePermission) { day in
                    selectedDate = day
                    tab = .calendar
                }
            case .calendar:
                CalendarPage(selectedDate: $selectedDate, store: store, notifications: notifications) { date in
                    let existing = store.customDates.first { chinaCalendar.isDate($0.date, inSameDayAs: date) }
                    dateEditor = DateEditorRoute(date: date, item: existing)
                }
            case .settings:
                SettingsPage(store: store, notifications: notifications, appearance: $appearanceMode,
                             onPermission: handlePermission) {
                    dateEditor = DateEditorRoute(date: $0?.date ?? Date(), item: $0)
                }
            }
        }
    }

    private func handlePermission() {
        if notifications.permission == .notDetermined {
            Task { await notifications.authorize() }
        } else {
            #if os(iOS)
            if let settings = URL(string: UIApplication.openSettingsURLString) { openURL(settings) }
            #else
            if let settings = URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension") {
                openURL(settings)
            }
            #endif
        }
    }
}
