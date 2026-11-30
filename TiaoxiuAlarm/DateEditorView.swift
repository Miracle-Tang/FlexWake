import SwiftUI

struct DateEditorRoute: Identifiable {
    let date: Date
    let item: CustomDateItem?
    var id: String { item?.id.uuidString ?? ChinaDate.key.string(from: date) }
}

struct DateEditorView: View {
    @Environment(\.wake) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var date: Date
    @State private var kind: CustomDateKind
    @State private var showDelete = false
    @State private var showReplace = false

    let route: DateEditorRoute
    let existing: [CustomDateItem]
    let onSave: (Date, CustomDateKind, UUID?) -> Void
    let onDelete: (UUID) -> Void

    init(route: DateEditorRoute, existing: [CustomDateItem], onSave: @escaping (Date, CustomDateKind, UUID?) -> Void,
         onDelete: @escaping (UUID) -> Void) {
        self.route = route
        self.existing = existing
        self.onSave = onSave
        self.onDelete = onDelete
        _date = State(initialValue: route.date)
        _kind = State(initialValue: route.item?.kind ?? .holiday)
    }

    var body: some View {
        NavigationStack {
            WakePage {
                VStack(alignment: .leading, spacing: 10) {
                    SectionHeading(title: "日期", detail: "北京时间")
                    DatePicker("选择日期", selection: $date, displayedComponents: .date)
                        .environment(\.calendar, chinaCalendar)
                        .environment(\.timeZone, chinaCalendar.timeZone)
                        .environment(\.locale, Locale(identifier: "zh_CN"))
                        .datePickerStyle(.graphical)
                        .labelsHidden()
                        .accessibilityIdentifier("override.date")
                }
                .wakeCard(padding: 13)
                VStack(alignment: .leading, spacing: 10) {
                    SectionHeading(title: "当天安排")
                    ForEach(CustomDateKind.allCases) { option in
                        kindButton(option)
                    }
                    Text("自定义日期优先于内置日历和闹钟作息。")
                        .font(.footnote).foregroundStyle(palette.muted)
                }
                .wakeCard()
                if let item = route.item {
                    Button("删除自定义日期", systemImage: "trash", role: .destructive) { showDelete = true }
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .confirmationDialog("删除这个自定义日期？", isPresented: $showDelete, titleVisibility: .visible) {
                            Button("删除自定义日期", role: .destructive) {
                                onDelete(item.id)
                                dismiss()
                            }
                        }
                }
            }
            .navigationTitle(route.item == nil ? "添加自定义日期" : "编辑自定义日期")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        if existing.contains(where: { $0.id != route.item?.id && chinaCalendar.isDate($0.date, inSameDayAs: date) }) {
                            showReplace = true
                        } else {
                            save()
                        }
                    }
                    .fontWeight(.semibold)
                    .accessibilityIdentifier("override.save")
                }
            }
            .alert("替换已有安排？", isPresented: $showReplace) {
                Button("取消", role: .cancel) {}
                Button("替换", action: save)
            } message: {
                Text("\(ChinaDate.full.string(from: date))已有自定义日期。")
            }
        }
    }

    private func kindButton(_ option: CustomDateKind) -> some View {
        Button {
            kind = option
        } label: {
            HStack(spacing: 10) {
                WakeIcon(systemName: option.icon, foreground: palette.color(for: option), background: palette.fill(for: option), size: 36)
                Text(option == .holiday ? "放假 · 不响铃" : "补班 · 响铃")
                    .font(.subheadline.bold())
                Spacer()
                Image(systemName: kind == option ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(kind == option ? palette.accent : palette.muted)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: 48)
            .padding(.horizontal, 6)
            .background(kind == option ? palette.accentSoft : .clear, in: RoundedRectangle(cornerRadius: 12))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(kind == option ? .isSelected : [])
        .accessibilityIdentifier("override.\(option.mark)")
    }

    private func save() {
        onSave(date, kind, route.item?.id)
        dismiss()
    }
}
