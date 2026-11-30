import SwiftUI

enum MainTab: String, CaseIterable {
    case alarms = "闹钟"
    case calendar = "日历"
    case settings = "设置"

    var icon: String {
        switch self {
        case .alarms: "alarm"
        case .calendar: "calendar"
        case .settings: "slider.horizontal.3"
        }
    }
}

struct MainTabs<Content: View>: View {
    @Environment(\.wake) private var palette
    @Binding var selection: MainTab
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 0) {
                    palette.line.frame(height: 1)
                    HStack(spacing: 8) {
                        ForEach(MainTab.allCases, id: \.self) { tab in
                            Button {
                                selection = tab
                            } label: {
                                VStack(spacing: 4) {
                                    Image(systemName: tab.icon)
                                        .font(.body.weight(.semibold))
                                    Text(tab.rawValue).font(.caption.weight(selection == tab ? .bold : .medium))
                                }
                                .foregroundStyle(selection == tab ? palette.accent : palette.muted)
                                .frame(maxWidth: .infinity, minHeight: 49)
                                .padding(.vertical, 3)
                                .background(selection == tab ? palette.accentSoft : .clear, in: RoundedRectangle(cornerRadius: 17))
                                .contentShape(.rect)
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(selection == tab ? .isSelected : [])
                            .accessibilityIdentifier("tab.\(tab.icon)")
                        }
                    }
                    .frame(maxWidth: 400)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity)
                }
                .background(palette.surface.ignoresSafeArea(edges: .bottom))
                .accessibilityElement(children: .contain)
                .accessibilityLabel("主导航")
            }
    }
}
