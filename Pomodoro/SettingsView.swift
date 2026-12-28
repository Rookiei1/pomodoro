import SwiftUI

struct SettingsView: View {
    @ObservedObject var store: PomodoroStore
    @State private var confirmingClear = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                presetCard

                durationCard

                behaviorCard

                widgetGuide
                dataCard
            }
            .padding(.horizontal, 24)
            .padding(.top, 14)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .alert("清空专注记录", isPresented: $confirmingClear) {
            Button("取消", role: .cancel) {}
            Button("清空记录", role: .destructive) {
                store.clearHistory()
            }
        } message: {
            Text("确认清空所有已保存的专注番茄记录吗？当前计时设置不会受影响。")
        }
    }

    private var presetCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(store.phaseStartedAt == nil ? "快捷预设" : "快捷预设 · 新时长下轮生效")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(store.theme.ink)

            HStack(spacing: 10) {
                presetButton(title: "经典番茄", subtitle: "25 / 5 / 15", focus: 25, short: 5, long: 15)
                presetButton(title: "深度心流", subtitle: "45 / 10 / 20", focus: 45, short: 10, long: 20)
                presetButton(title: "轻量冲刺", subtitle: "15 / 3 / 10", focus: 15, short: 3, long: 10)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(store.theme.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(store.theme.track, lineWidth: 0.75)
        )
    }

    private func presetButton(title: String, subtitle: String, focus: Int, short: Int, long: Int) -> some View {
        let active = store.settings.focusMinutes == focus
            && store.settings.shortBreakMinutes == short
            && store.settings.longBreakMinutes == long
        return Button {
            store.applyPreset(focus: focus, shortBreak: short, longBreak: long)
        } label: {
            VStack(spacing: 4) {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(store.theme.ink)
                Text(subtitle)
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(active ? store.theme.accent : store.theme.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(active ? store.theme.accent.opacity(0.22) : store.theme.track)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(active ? store.theme.accent : store.theme.track, lineWidth: 0.75)
            )
        }
        .buttonStyle(.plain)
    }

    private var durationCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("时长与周期")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(store.theme.ink)

            stepperRow(
                title: "专注时长",
                valueText: "\(store.settings.focusMinutes) 分钟",
                onDecrement: { adjustSetting { $0.focusMinutes -= 5 } },
                onIncrement: { adjustSetting { $0.focusMinutes += 5 } }
            )

            Divider().overlay(store.theme.track)

            stepperRow(
                title: "短休时长",
                valueText: "\(store.settings.shortBreakMinutes) 分钟",
                onDecrement: { adjustSetting { $0.shortBreakMinutes -= 1 } },
                onIncrement: { adjustSetting { $0.shortBreakMinutes += 1 } }
            )

            Divider().overlay(store.theme.track)

            stepperRow(
                title: "长休时长",
                valueText: "\(store.settings.longBreakMinutes) 分钟",
                onDecrement: { adjustSetting { $0.longBreakMinutes -= 5 } },
                onIncrement: { adjustSetting { $0.longBreakMinutes += 5 } }
            )

            Divider().overlay(store.theme.track)

            stepperRow(
                title: "长休间隔",
                valueText: "每 \(store.settings.longBreakInterval) 个番茄",
                onDecrement: { adjustSetting { $0.longBreakInterval -= 1 } },
                onIncrement: { adjustSetting { $0.longBreakInterval += 1 } }
            )
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(store.theme.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(store.theme.track, lineWidth: 0.75)
        )
    }

    private func stepperRow(
        title: String,
        valueText: String,
        onDecrement: @escaping () -> Void,
        onIncrement: @escaping () -> Void
    ) -> some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(store.theme.ink)
            Spacer()
            Text(valueText)
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundStyle(store.theme.secondary)
                .padding(.trailing, 8)
            HStack(spacing: 8) {
                Button(action: onDecrement) {
                    Image(systemName: "minus")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(store.theme.ink)
                        .frame(width: 32, height: 32)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(store.theme.track)
                        )
                }
                .buttonStyle(.plain)

                Button(action: onIncrement) {
                    Image(systemName: "plus")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(store.theme.ink)
                        .frame(width: 32, height: 32)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(store.theme.track)
                        )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var behaviorCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("自动化与提醒")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(store.theme.ink)

            Toggle(isOn: binding(for: \.autoStartBreaks)) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("专注结束后自动开始休息")
                        .font(.subheadline)
                        .foregroundStyle(store.theme.ink)
                    Text("无需手动点击，直接进入短休或长休")
                        .font(.caption2)
                        .foregroundStyle(store.theme.secondary)
                }
            }
            .tint(store.theme.accent)

            Divider().overlay(store.theme.track)

            Toggle(isOn: binding(for: \.autoStartFocus)) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("休息结束后自动开始专注")
                        .font(.subheadline)
                        .foregroundStyle(store.theme.ink)
                    Text("连续循环番茄工作流")
                        .font(.caption2)
                        .foregroundStyle(store.theme.secondary)
                }
            }
            .tint(store.theme.accent)

            Divider().overlay(store.theme.track)

            Toggle(isOn: binding(for: \.notificationsEnabled)) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("到点本地通知提醒")
                        .font(.subheadline)
                        .foregroundStyle(store.theme.ink)
                    Text("锁屏或切到后台时发送完成提醒")
                        .font(.caption2)
                        .foregroundStyle(store.theme.secondary)
                }
            }
            .tint(store.theme.accent)

            Divider().overlay(store.theme.track)

            Toggle(isOn: binding(for: \.keepScreenAwake)) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("计时期间保持屏幕常亮")
                        .font(.subheadline)
                        .foregroundStyle(store.theme.ink)
                    Text("放在桌面作为专注时钟时不自动息屏")
                        .font(.caption2)
                        .foregroundStyle(store.theme.secondary)
                }
            }
            .tint(store.theme.accent)

            Divider().overlay(store.theme.track)

            Toggle(isOn: binding(for: \.hapticsEnabled)) {
                Text("按钮与完成触感反馈")
                    .font(.subheadline)
                    .foregroundStyle(store.theme.ink)
            }
            .tint(store.theme.accent)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(store.theme.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(store.theme.track, lineWidth: 0.75)
        )
    }

    private var widgetGuide: some View {
        DisclosureGroup {
            VStack(alignment: .leading, spacing: 12) {
                Text("在主屏幕长按空白处，选择添加小组件，搜索「番茄钟」。可以选计时器或专注统计。")
                Text("长按锁屏，轻点「自定」添加小组件。开始计时后，支持的设备还会显示实时活动与灵动岛。")
                if #available(iOS 18.0, *) {
                    Text("打开控制中心，轻点「＋」添加番茄钟，随时开始或暂停。")
                }
            }
            .font(.footnote).foregroundStyle(store.theme.secondary).padding(.top, 8)
        } label: {
            Label("如何添加小组件", systemImage: "square.grid.2x2")
                .font(.subheadline.weight(.semibold))
        }
        .foregroundStyle(store.theme.ink)
        .padding(16).background(store.theme.card, in: RoundedRectangle(cornerRadius: 18))
    }

    private var dataCard: some View {
        let jsonString = (try? String(data: store.exportJSONData(), encoding: .utf8)) ?? "{}"
        return VStack(alignment: .leading, spacing: 12) {
            Text("数据与备份")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(store.theme.ink)

            ShareLink(item: jsonString, preview: SharePreview("Pomodoro 专注记录备份.json")) {
                HStack {
                    Label("导出 JSON 备份", systemImage: "square.and.arrow.up")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(store.theme.ink)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(store.theme.secondary)
                }
                .padding(.vertical, 6)
            }
            .buttonStyle(.plain)

            Divider().overlay(store.theme.track)

            Button(role: .destructive) {
                confirmingClear = true
            } label: {
                HStack {
                    Label("清空历史专注记录", systemImage: "trash")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(store.theme.accent)
                    Spacer()
                }
                .padding(.vertical, 6)
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(store.theme.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(store.theme.track, lineWidth: 0.75)
        )
    }

    private func adjustSetting(_ mutate: (inout PomodoroSettings) -> Void) {
        var next = store.settings
        mutate(&next)
        store.updateSettings(next)
    }

    private func binding(for keyPath: WritableKeyPath<PomodoroSettings, Bool>) -> Binding<Bool> {
        Binding(
            get: { store.settings[keyPath: keyPath] },
            set: { newValue in
                var next = store.settings
                next[keyPath: keyPath] = newValue
                store.updateSettings(next)
            }
        )
    }
}
