import SwiftUI

struct WelcomeView: View {
    @Environment(\.wake) private var palette
    let onStart: () -> Void

    var body: some View {
        WakePage {
            VStack(alignment: .leading, spacing: 20) {
                HStack(spacing: 8) {
                    WakeIcon(systemName: "alarm.fill", foreground: WakePalette.ink, background: WakePalette.peach, size: 38)
                    Text("FlexWake").font(.title3.bold())
                }
                ZStack(alignment: .bottomLeading) {
                    SunHorizon().frame(height: 270)
                    VStack(alignment: .leading, spacing: 8) {
                        Text("调休闹钟")
                            .font(.subheadline.bold())
                            .foregroundStyle(WakePalette.peach)
                        Text("按你的作息\n准时醒来")
                            .font(.largeTitle.bold())
                            .foregroundStyle(.white)
                            .accessibilityAddTraits(.isHeader)
                    }
                    .padding(22)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(WakePalette.ink, in: RoundedRectangle(cornerRadius: 28))
                .clipShape(RoundedRectangle(cornerRadius: 28))

                VStack(alignment: .leading, spacing: 14) {
                    feature("智能调休", detail: "假期安心休息，补班日照常唤醒。", icon: "calendar.badge.clock")
                    Divider().overlay(palette.line)
                    feature("自定义日期", detail: "临时放假或补班，随时修改。", icon: "calendar.badge.plus")
                }
                .wakeCard()
                Button("开始使用", action: onStart)
                    .buttonStyle(WakePrimaryStyle())
            }
            .padding(.top, 14)
        }
    }

    private func feature(_ title: String, detail: String, icon: String) -> some View {
        HStack(spacing: 12) {
            WakeIcon(systemName: icon, foreground: palette.accent, background: palette.accentSoft)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(palette.muted)
            }
        }
    }
}
