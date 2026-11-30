import AVFoundation
import SwiftUI

enum AlarmEditorRoute: Identifiable {
    case new
    case edit(AlarmModel)

    var id: String {
        switch self {
        case .new: "new"
        case .edit(let alarm): alarm.id.uuidString
        }
    }

    var alarm: AlarmModel? {
        if case let .edit(alarm) = self { return alarm }
        return nil
    }
}

struct AlarmEditorView: View {
    @Environment(\.wake) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var draft: AlarmModel
    @State private var time: Date
    @State private var showDelete = false
    @State private var player: AVAudioPlayer?
    @State private var playing = false
    @State private var previewFailed = false
    @State private var sound = AlarmModel.Sound.morning

    let route: AlarmEditorRoute
    let onSave: (AlarmModel) -> Void
    let onDelete: (UUID) -> Void

    init(route: AlarmEditorRoute, onSave: @escaping (AlarmModel) -> Void, onDelete: @escaping (UUID) -> Void) {
        self.route = route
        self.onSave = onSave
        self.onDelete = onDelete
        let alarm = route.alarm ?? AlarmModel()
        _draft = State(initialValue: alarm)
        _sound = State(initialValue: alarm.sound)
        _time = State(initialValue: chinaCalendar.date(bySettingHour: alarm.hour, minute: alarm.minute, second: 0, of: Date()) ?? Date())
    }

    var body: some View {
        NavigationStack {
            WakePage {
                timeCard
                VStack(alignment: .leading, spacing: 10) {
                    SectionHeading(title: "闹钟名称")
                    TextField("起床闹钟", text: $draft.title)
                        .textFieldStyle(.plain)
                        .frame(minHeight: 44)
                        .padding(.horizontal, 13)
                        .background(palette.raised, in: RoundedRectangle(cornerRadius: 12))
                        .accessibilityIdentifier("editor.name")
                }
                .wakeCard()
                repeatCard
                soundCard
                snoozeCard
                if route.alarm != nil {
                    Button("删除闹钟", systemImage: "trash", role: .destructive) { showDelete = true }
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .confirmationDialog("删除这个闹钟？", isPresented: $showDelete, titleVisibility: .visible) {
                            Button("删除闹钟", role: .destructive) {
                                onDelete(draft.id)
                                dismiss()
                            }
                        }
                }
            }
            .navigationTitle(route.alarm == nil ? "添加闹钟" : "编辑闹钟")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存", action: save)
                        .fontWeight(.semibold).accessibilityIdentifier("editor.save")
                }
            }
        }
        .onDisappear(perform: stopPreview)
        .onChange(of: sound) { stopPreview() }
        .task(id: playing) {
            guard playing else { return }
            do {
                try await Task.sleep(for: .seconds(6))
                stopPreview()
            } catch { return }
        }
    }

    private var timeCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionHeading(title: "响铃时间", detail: "北京时间")
            DatePicker("响铃时间", selection: $time, displayedComponents: .hourAndMinute)
                #if os(iOS)
                .datePickerStyle(.wheel)
                #endif
                .environment(\.calendar, chinaCalendar)
                .environment(\.timeZone, chinaCalendar.timeZone)
                .environment(\.locale, Locale(identifier: "zh_CN"))
                .labelsHidden()
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier("editor.time")
        }
        .wakeCard()
    }

    private var repeatCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeading(title: "作息规则")
            ForEach(AlarmModel.RepeatMode.allCases) { mode in
                Button {
                    draft.repeatMode = mode
                } label: {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(mode.label).font(.subheadline.bold())
                            Text(mode.detail).font(.footnote).foregroundStyle(palette.muted)
                        }
                        Spacer()
                        Image(systemName: draft.repeatMode == mode ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(draft.repeatMode == mode ? palette.accent : palette.muted)
                            .accessibilityHidden(true)
                    }
                    .frame(minHeight: 45)
                    .padding(.horizontal, 10)
                    .background(draft.repeatMode == mode ? palette.accentSoft : .clear, in: RoundedRectangle(cornerRadius: 12))
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(draft.repeatMode == mode ? .isSelected : [])
            }
        }
        .wakeCard()
    }

    private var soundCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeading(title: "铃声")
            HStack {
                Picker("选择铃声", selection: $sound) {
                    ForEach(AlarmModel.Sound.allCases) { Text($0.rawValue).tag($0) }
                }
                .labelsHidden()
                .frame(minHeight: 44)
                .accessibilityIdentifier("editor.sound")
                Spacer()
                if sound == .morning {
                    Button(playing ? "停止试听" : "试听", systemImage: playing ? "stop.fill" : "play.fill", action: preview)
                        .font(.subheadline.weight(.semibold))
                        .frame(minHeight: 44)
                }
            }
            Text(previewFailed ? "无法播放试听，请重试。" : sound.detail)
                .font(.footnote).foregroundStyle(palette.muted)
        }
        .wakeCard()
    }

    private var snoozeCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle("稍后提醒", isOn: $draft.snoozeEnabled)
                .font(.headline)
                .frame(minHeight: 44)
            if draft.snoozeEnabled {
                Stepper("间隔 \(draft.snoozeDuration) 分钟", value: $draft.snoozeDuration, in: 1...30)
            }
            Text("长按闹钟通知可选择稍后提醒。声音与振动由系统通知设置控制。")
                .font(.footnote).foregroundStyle(palette.muted)
        }
        .wakeCard()
    }

    private func preview() {
        if playing {
            stopPreview()
            return
        }
        previewFailed = false
        guard let url = Bundle.main.url(forResource: "alarm_ring", withExtension: "wav"),
              let audio = try? AVAudioPlayer(contentsOf: url),
              audio.play() else {
            previewFailed = true
            return
        }
        player = audio
        playing = true
    }

    private func stopPreview() {
        player?.stop()
        player = nil
        playing = false
        previewFailed = false
    }

    private func save() {
        let components = chinaCalendar.dateComponents([.hour, .minute], from: time)
        draft.hour = components.hour ?? draft.hour
        draft.minute = components.minute ?? draft.minute
        let title = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        draft.title = title.isEmpty ? "起床闹钟" : title
        draft.soundName = sound.rawValue
        onSave(draft)
        dismiss()
    }
}
