import SwiftUI

struct FocusTimerView: View {
    @ObservedObject var store: PomodoroStore
    @Binding var page: AppTab?
    @State private var customTagDraft = ""
    @State private var editingTag = false
    @State private var pendingPhase: PomodoroPhase?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var skin: Companion { store.theme }

    var body: some View {
        GeometryReader { proxy in
            let height = proxy.size.height
            let compact = height < 650
            ScrollView {
                VStack(spacing: 0) {
                    header
                    Spacer(minLength: 14)
                    phaseSelector
                    Spacer(minLength: 8)
                    character(side: min(proxy.size.width * 0.64, max(155, height * 0.31)))
                    clock(compact: compact)
                    tagMenu
                    Spacer(minLength: 28)
                    controls
                    Spacer(minLength: 22)
                    cycle
                    Spacer(minLength: 15)
                }
                .frame(maxWidth: .infinity, minHeight: height)
                .padding(.horizontal, compact ? 20 : 26)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
        }
        .foregroundStyle(skin.ink)
        .alert("自定义专注标签", isPresented: $editingTag) {
            TextField("例如：背单词、写方案", text: $customTagDraft)
            Button("取消", role: .cancel) {}
            Button("确定") {
                let trimmed = customTagDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty { store.selectedTag = String(trimmed.prefix(16)) }
            }
        }
        .confirmationDialog("切换后会放弃这段计时", isPresented: Binding(
            get: { pendingPhase != nil }, set: { if !$0 { pendingPhase = nil } }
        ), titleVisibility: .visible, presenting: pendingPhase) { phase in
            Button("切换到\(phase.title)", role: .destructive) { store.selectPhase(phase) }
            Button("取消", role: .cancel) {}
        }
    }

    private var header: some View {
        let stats = store.summary()
        return HStack(spacing: 6) {
            Button { page = .stats } label: {
                HStack(spacing: 7) {
                    Image(systemName: "chart.bar.fill").foregroundStyle(skin.accent)
                    Text("今日 \(stats.todayMinutes) 分钟").monospacedDigit()
                    Image(systemName: "chevron.right").font(.caption2.bold()).foregroundStyle(skin.secondary)
                }
                .font(.subheadline.weight(.semibold))
                .frame(minHeight: 44)
            }
            .accessibilityIdentifier("tab-stats")
            Spacer()
            Button { page = .skins } label: {
                Image(systemName: "tshirt").frame(width: 44, height: 44)
            }
            .accessibilityLabel("更换皮肤")
            .accessibilityIdentifier("tab-skins")
            Button { page = .settings } label: {
                Image(systemName: "slider.horizontal.3").frame(width: 44, height: 44)
            }
            .accessibilityLabel("计时设置")
            .accessibilityIdentifier("tab-settings")
        }
        .font(.system(size: 21, weight: .medium))
        .buttonStyle(.plain)
        .padding(.top, 6)
        .overlay(alignment: .bottomLeading) {
            if store.lastSaveFailed {
                Text("本次更改未保存，请检查可用空间").font(.caption).foregroundStyle(.red).offset(y: 15)
            }
        }
    }

    private var phaseSelector: some View {
        HStack(spacing: 0) {
            ForEach(PomodoroPhase.allCases) { item in
                let selected = store.phase == item
                Button {
                    guard !selected else { return }
                    if store.phaseStartedAt != nil { pendingPhase = item } else { store.selectPhase(item) }
                } label: {
                    Text(item.title)
                        .font(.subheadline.weight(selected ? .bold : .medium))
                        .foregroundStyle(selected ? skin.ink : skin.secondary)
                        .frame(maxWidth: .infinity, minHeight: 38)
                        .background {
                            if selected {
                                Capsule().fill(.white).shadow(color: skin.ink.opacity(0.09), radius: 3, y: 2)
                            }
                        }
                        .contentShape(Capsule())
                }
                .accessibilityIdentifier("phase-" + item.rawValue)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .buttonStyle(.plain)
        .padding(4)
        .frame(maxWidth: 280)
        .background(skin.track, in: Capsule())
    }

    private func character(side: CGFloat) -> some View {
        Button { page = .skins } label: {
            ZStack {
                Image(systemName: "sparkle")
                    .font(.system(size: side * 0.10, weight: .medium))
                    .foregroundStyle(Color(rgb: 0xF5B63D))
                    .offset(x: -side * 0.49, y: -side * 0.14)
                Image(systemName: store.phase == .focus ? "music.note" : "zzz")
                    .font(.system(size: side * 0.105, weight: .bold))
                    .rotationEffect(.degrees(12))
                    .foregroundStyle(skin.accent)
                    .offset(x: side * 0.45, y: -side * 0.29)
                Image(systemName: "sparkle")
                    .foregroundStyle(Color(rgb: 0xF5B63D))
                    .offset(x: side * 0.5, y: side * 0.18)
                Buddy(skin: skin)
                    .frame(width: side, height: side)
                    .id(skin.id)
                    .transition(.opacity)
                    .phaseAnimator([false, true]) { view, up in
                        view.offset(y: up && store.isRunning && !reduceMotion ? -5 : 0)
                    } animation: { _ in .easeInOut(duration: 1.9) }
            }
        }
        .buttonStyle(.plain)
        .accessibilityHint("轻点更换伙伴")
    }

    private func clock(compact: Bool) -> some View {
        TimelineView(.periodic(from: .now, by: 1)) { tick in
            let remaining = store.remainingSeconds(at: tick.date)
            VStack(spacing: 8) {
                Text(PomodoroFormat.clockString(seconds: remaining))
                    .font(.system(size: compact ? 82 : 96, weight: .bold, design: .rounded))
                    .monospacedDigit().tracking(-3)
                    .lineLimit(1).minimumScaleFactor(0.55)
                    .contentTransition(.numericText(countsDown: true))
                    .accessibilityIdentifier("countdown-label")
                    .accessibilityLabel("剩余 \(remaining / 60) 分 \(remaining % 60) 秒")
                if store.phaseStartedAt != nil {
                    ProgressView(value: store.progress(at: tick.date))
                        .tint(skin.accent).frame(maxWidth: 210)
                }
            }
        }
    }

    private var tagMenu: some View {
        Menu {
            ForEach(PomodoroFormat.presetTags, id: \.self) { tag in
                Button { store.selectedTag = tag } label: {
                    if store.selectedTag == tag { Label(tag, systemImage: "checkmark") }
                    else { Text(tag) }
                }
            }
            Divider()
            Button {
                customTagDraft = store.selectedTag
                editingTag = true
            } label: { Label("自定义标签", systemImage: "pencil") }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "tag.fill").font(.caption).foregroundStyle(skin.accent)
                Text(store.selectedTag).font(.subheadline.weight(.medium)).lineLimit(1)
                Image(systemName: "chevron.down").font(.caption2.bold())
            }
            .foregroundStyle(skin.secondary)
            .frame(minHeight: 44)
        }
        .accessibilityIdentifier("tag-selector")
        .disabled(store.phase != .focus)
        .overlay {
            if store.phase != .focus {
                Text(store.phase == .shortBreak ? "让眼睛放松一下" : "伸个懒腰，喝点水")
                    .font(.subheadline).foregroundStyle(skin.secondary)
                    .frame(maxWidth: .infinity, minHeight: 44).background(skin.background)
            }
        }
    }

    private var controls: some View {
        HStack(spacing: 14) {
            Button { store.resetCurrentPhase() } label: {
                Image(systemName: "arrow.counterclockwise")
                    .frame(width: 54, height: 54).background(skin.card, in: Circle())
            }
            .accessibilityLabel("重置当前阶段")
            .accessibilityIdentifier("reset-button")
            Button { store.toggle() } label: {
                HStack(spacing: 9) {
                    Image(systemName: store.isRunning ? "pause.fill" : "play.fill").font(.body.bold())
                    Text(store.isRunning ? "暂停" : (store.phaseStartedAt == nil ? "开始" : "继续") + store.phase.title)
                        .font(.headline.bold()).lineLimit(1).minimumScaleFactor(0.65)
                }
                .frame(maxWidth: .infinity, minHeight: 60)
                .foregroundStyle(.white)
                .background(skin.accent, in: Capsule())
                .shadow(color: skin.accent.opacity(0.18), radius: 9, y: 5)
            }
            .accessibilityIdentifier("primary-toggle-button")
            Button { store.skipPhase() } label: {
                Image(systemName: "forward.end.fill")
                    .frame(width: 54, height: 54).background(skin.card, in: Circle())
            }
            .accessibilityLabel("跳过当前阶段")
            .accessibilityIdentifier("skip-button")
        }
        .font(.title3.weight(.semibold))
        .buttonStyle(.plain)
        .frame(maxWidth: 360)
    }

    private var cycle: some View {
        let total = store.settings.longBreakInterval
        let completed = store.phase == .longBreak && store.completedFocusInCycle == 0 ? total : store.completedFocusInCycle
        return HStack(spacing: 7) {
            ForEach(0..<total, id: \.self) { index in
                let current = store.phase == .focus && index == completed
                Capsule().fill(index < completed || current ? skin.accent : skin.ink.opacity(0.15))
                    .frame(width: current ? 21 : 8, height: 8)
            }
            Text("\(min(total, completed + (store.phase == .focus ? 1 : 0))) / \(total)")
                .monospacedDigit().font(.caption.weight(.semibold))
                .foregroundStyle(skin.secondary).padding(.leading, 4)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("本组已完成 \(completed) 个番茄，每 \(total) 个长休一次")
    }
}
