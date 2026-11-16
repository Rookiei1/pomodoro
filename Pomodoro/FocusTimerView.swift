import SwiftUI

struct FocusSecondSchedule: TimelineSchedule {
    func entries(from startDate: Date, mode: TimelineScheduleMode) -> AnySequence<Date> {
        AnySequence { () -> AnyIterator<Date> in
            var sentNow = false
            var next = Date(timeIntervalSince1970: floor(startDate.timeIntervalSince1970) + 1.0)
            return AnyIterator {
                if !sentNow {
                    sentNow = true
                    return startDate
                }
                if mode == .lowFrequency {
                    return nil
                }
                let value = next
                next = value.addingTimeInterval(1.0)
                return value
            }
        }
    }
}

struct FocusTimerView: View {
    @ObservedObject var store: PomodoroStore
    @State private var showingTagPicker = false
    @State private var customTagDraft = ""
    @State private var showingCustomTagAlert = false

    private let timerTick = Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()

    var body: some View {
        TimelineView(FocusSecondSchedule()) { context in
            let _ = context.date
            let now = Date()
            let remaining = store.remainingSeconds(at: now)
            let progress = store.progress(at: now)
            let accent = PomodoroTheme.accent(for: store.phase)
            let todaySummary = store.summary(at: now)

            ScrollView {
                VStack(spacing: 22) {
                    headerBar(accent: accent)

                    phaseSelector(accent: accent, now: now)

                    tagPill(accent: accent)

                    timerDial(
                        remaining: remaining,
                        progress: progress,
                        accent: accent
                    )
                    .padding(.vertical, 4)

                    cycleDots(accent: accent)

                    controlRow(accent: accent, now: now)

                    todayFooterCard(summary: todaySummary, accent: accent)
                }
                .padding(.horizontal, 24)
                .padding(.top, 14)
                .padding(.bottom, 20)
            }
            .scrollIndicators(.hidden)
        }
        .onReceive(timerTick) { now in
            store.tick(at: now)
        }
        .alert("自定义专注标签", isPresented: $showingCustomTagAlert) {
            TextField("例如：背单词、写方案", text: $customTagDraft)
            Button("取消", role: .cancel) {}
            Button("确定") {
                let trimmed = customTagDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty {
                    store.selectedTag = String(trimmed.prefix(16))
                }
            }
        } message: {
            Text("输入当前专注事项的名称（最多 16 个字）")
        }
    }

    private func headerBar(accent: Color) -> some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Circle()
                        .fill(accent)
                        .frame(width: 8, height: 8)
                    Text("POMODORO")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .tracking(3)
                        .foregroundStyle(PomodoroTheme.secondaryText)
                }
                Text(store.phase.subtitle)
                    .font(.footnote)
                    .foregroundStyle(PomodoroTheme.faintText)
            }
            Spacer()
            Text("第 \(store.completedFocusInCycle + 1) / \(store.settings.longBreakInterval) 轮")
                .font(.caption.weight(.semibold).monospacedDigit())
                .foregroundStyle(PomodoroTheme.secondaryText)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    Capsule(style: .continuous)
                        .fill(PomodoroTheme.card)
                )
                .overlay(
                    Capsule(style: .continuous)
                        .stroke(PomodoroTheme.line, lineWidth: 0.75)
                )
        }
    }

    private func phaseSelector(accent: Color, now: Date) -> some View {
        HStack(spacing: 8) {
            ForEach(PomodoroPhase.allCases) { item in
                let isSelected = (store.phase == item)
                Button {
                    if store.phase != item {
                        store.selectPhase(item, at: now)
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: item.symbolName)
                            .font(.system(size: 12, weight: .semibold))
                        Text(item.title)
                            .font(.subheadline.weight(isSelected ? .semibold : .medium))
                    }
                    .foregroundStyle(isSelected ? Color.white : PomodoroTheme.secondaryText)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        Capsule(style: .continuous)
                            .fill(isSelected ? accent.opacity(0.24) : PomodoroTheme.card)
                    )
                    .overlay(
                        Capsule(style: .continuous)
                            .stroke(isSelected ? accent.opacity(0.8) : PomodoroTheme.line.opacity(0.6), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("phase-\(item.rawValue)")
            }
        }
    }

    private func tagPill(accent: Color) -> some View {
        VStack(spacing: 10) {
            Menu {
                ForEach(PomodoroFormat.presetTags, id: \.self) { tag in
                    Button {
                        store.selectedTag = tag
                    } label: {
                        HStack {
                            Text(tag)
                            if store.selectedTag == tag {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
                Divider()
                Button {
                    customTagDraft = store.selectedTag
                    showingCustomTagAlert = true
                } label: {
                    Label("自定义标签…", systemImage: "pencil")
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "tag.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(accent)
                    Text(store.selectedTag)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(PomodoroTheme.primaryText)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(PomodoroTheme.secondaryText)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(
                    Capsule(style: .continuous)
                        .fill(PomodoroTheme.card)
                )
                .overlay(
                    Capsule(style: .continuous)
                        .stroke(PomodoroTheme.line, lineWidth: 0.75)
                )
            }
            .accessibilityIdentifier("tag-selector")
        }
    }

    private func timerDial(remaining: Int, progress: Double, accent: Color) -> some View {
        ZStack {
            Circle()
                .stroke(PomodoroTheme.cardElevated, lineWidth: 14)

            Circle()
                .trim(from: 0, to: max(0.005, CGFloat(progress)))
                .stroke(
                    AngularGradient(
                        gradient: Gradient(colors: [accent.opacity(0.75), accent]),
                        center: .center,
                        startAngle: .degrees(-90),
                        endAngle: .degrees(270)
                    ),
                    style: StrokeStyle(lineWidth: 14, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.25), value: progress)

            VStack(spacing: 10) {
                Text(store.isRunning ? "进行中" : "已就绪")
                    .font(.caption.weight(.semibold))
                    .tracking(2)
                    .foregroundStyle(store.isRunning ? accent : PomodoroTheme.secondaryText)

                Text(PomodoroFormat.clockString(seconds: remaining))
                    .font(.system(size: 64, weight: .light, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(PomodoroTheme.primaryText)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
                    .accessibilityIdentifier("countdown-label")

                Text("\(store.phase.title) · \(store.totalPhaseSeconds / 60) 分钟")
                    .font(.footnote)
                    .foregroundStyle(PomodoroTheme.secondaryText)
            }
            .padding(28)
        }
        .frame(width: 268, height: 268)
    }

    private func cycleDots(accent: Color) -> some View {
        HStack(spacing: 10) {
            ForEach(0..<store.settings.longBreakInterval, id: \.self) { index in
                let completed = index < store.completedFocusInCycle
                let current = index == store.completedFocusInCycle && store.phase == .focus
                Capsule(style: .continuous)
                    .fill(completed ? accent : (current ? accent.opacity(0.45) : PomodoroTheme.cardElevated))
                    .frame(width: current ? 24 : 10, height: 10)
                    .overlay(
                        Capsule(style: .continuous)
                            .stroke(completed || current ? accent.opacity(0.8) : PomodoroTheme.line, lineWidth: 0.75)
                    )
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("当前周期已完成 \(store.completedFocusInCycle) 个番茄，每 \(store.settings.longBreakInterval) 个番茄长休一次")
    }

    private func controlRow(accent: Color, now: Date) -> some View {
        HStack(spacing: 14) {
            Button {
                store.resetCurrentPhase(at: now)
            } label: {
                Image(systemName: "arrow.counterclockwise")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(PomodoroTheme.secondaryText)
                    .frame(width: 54, height: 54)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(PomodoroTheme.card)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(PomodoroTheme.line, lineWidth: 0.75)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("重置当前阶段")
            .accessibilityIdentifier("reset-button")

            Button {
                store.toggle(at: now)
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: store.isRunning ? "pause.fill" : "play.fill")
                        .font(.system(size: 18, weight: .bold))
                    Text(store.isRunning ? "暂停" : (store.pausedRemainingSeconds < store.totalPhaseSeconds ? "继续\(store.phase.title)" : "开始\(store.phase.title)"))
                        .font(.headline.weight(.semibold))
                }
                .foregroundStyle(Color.white)
                .frame(maxWidth: .infinity)
                .frame(height: 54)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(accent)
                )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("primary-toggle-button")

            Button {
                store.skipPhase(at: now)
            } label: {
                Image(systemName: "forward.end.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(PomodoroTheme.secondaryText)
                    .frame(width: 54, height: 54)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(PomodoroTheme.card)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(PomodoroTheme.line, lineWidth: 0.75)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("跳过当前阶段")
            .accessibilityIdentifier("skip-button")
        }
    }

    private func todayFooterCard(summary: FocusSummary, accent: Color) -> some View {
        HStack(spacing: 0) {
            footerStatItem(
                title: "今日番茄",
                value: "\(summary.todayCount)",
                unit: "个",
                accent: accent
            )
            Divider()
                .frame(height: 32)
                .overlay(PomodoroTheme.line)
            footerStatItem(
                title: "今日专注",
                value: "\(summary.todayMinutes)",
                unit: "分钟",
                accent: PomodoroTheme.primaryText
            )
            Divider()
                .frame(height: 32)
                .overlay(PomodoroTheme.line)
            footerStatItem(
                title: "连续专注",
                value: "\(summary.streakDays)",
                unit: "天",
                accent: PomodoroTheme.shortBreakAccent
            )
        }
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(PomodoroTheme.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(PomodoroTheme.line, lineWidth: 0.75)
        )
    }

    private func footerStatItem(title: String, value: String, unit: String, accent: Color) -> some View {
        VStack(spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value)
                    .font(.system(size: 20, weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundStyle(accent)
                Text(unit)
                    .font(.caption2)
                    .foregroundStyle(PomodoroTheme.secondaryText)
            }
            Text(title)
                .font(.caption2)
                .foregroundStyle(PomodoroTheme.faintText)
        }
        .frame(maxWidth: .infinity)
    }
}
