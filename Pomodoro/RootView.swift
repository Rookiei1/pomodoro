import SwiftUI
import Combine

enum AppTab: String, Identifiable {
    case focus, stats, settings, skins
    var id: Self { self }
    var title: String {
        switch self {
        case .focus: "专注"
        case .stats: "专注统计"
        case .settings: "计时设置"
        case .skins: "我的伙伴"
        }
    }
}

extension PomodoroStore {
    var theme: Companion { Companion.find(skin) }
}

struct RootView: View {
    @ObservedObject var store: PomodoroStore
    @State private var page: AppTab?
    @Environment(\.scenePhase) private var scenePhase
    private let ticks = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    init(store: PomodoroStore, initialTab: AppTab) {
        self.store = store
        _page = State(initialValue: initialTab == .focus ? nil : initialTab)
    }

    var body: some View {
        FocusTimerView(store: store, page: $page)
            .background(store.theme.background.ignoresSafeArea())
            .tint(store.theme.accent)
            .preferredColorScheme(.light)
            .sheet(item: $page) { item in
                NavigationStack {
                    Group {
                        switch item {
                        case .skins: Wardrobe(store: store)
                        case .stats: StatsHistoryView(store: store)
                        case .settings: SettingsView(store: store)
                        case .focus: EmptyView()
                        }
                    }
                    .background(store.theme.background.ignoresSafeArea())
                    .navigationTitle(item.title)
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("完成") { page = nil }.accessibilityIdentifier("tab-focus")
                        }
                    }
                }
                .tint(store.theme.accent)
                .presentationDragIndicator(.visible)
            }
            .onOpenURL { url in
                guard url.scheme == "rookiepomodoro" else { return }
                page = url.host == "stats" ? .stats : (url.host == "skins" ? .skins : nil)
                store.tick()
            }
            .onReceive(ticks) { date in
                if scenePhase == .active { store.tick(at: date) }
            }
            .onChange(of: scenePhase, initial: true) { _, phase in
                if phase == .active {
                    store.tick()
                    PomodoroFeedback.updateIdleTimer(isRunning: store.isRunning, keepAwake: store.settings.keepScreenAwake)
                    if store === TimerRuntime.store {
                        TimerRuntime.refresh()
                    }
                }
            }
    }
}

struct Wardrobe: View {
    @ObservedObject var store: PomodoroStore
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        ScrollView {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12),
                                      count: textSize.isAccessibilitySize ? 2 : 3), spacing: 14) {
                ForEach(Companion.all) { skin in
                    let selected = store.skin == skin.id
                    Button {
                        withAnimation(.easeOut(duration: 0.2)) { store.selectSkin(skin.id) }
                        PomodoroFeedback.triggerSelectionHaptic(enabled: store.settings.hapticsEnabled)
                    } label: {
                        VStack(spacing: 2) {
                            Buddy(skin: skin).padding(.horizontal, 7).accessibilityHidden(true)
                            Text(skin.name)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(skin.ink)
                                .lineLimit(1).minimumScaleFactor(0.6)
                        }
                        .padding(.top, 7).padding(.bottom, 14)
                        .background(skin.background, in: RoundedRectangle(cornerRadius: 22))
                        .overlay {
                            RoundedRectangle(cornerRadius: 22)
                                .stroke(selected ? skin.accent : skin.track, lineWidth: selected ? 2.5 : 1)
                        }
                        .overlay(alignment: .topTrailing) {
                            if selected {
                                Image(systemName: "checkmark.circle.fill")
                                    .symbolRenderingMode(.palette)
                                    .foregroundStyle(.white, skin.accent).padding(6)
                            }
                        }
                    }
                    .accessibilityIdentifier("skin-" + skin.id)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                    .buttonStyle(.plain)
                }
            }
            .padding(20)
            Text("桌面小组件和实时活动会跟随你的选择。")
                .font(.footnote).foregroundStyle(store.theme.secondary)
                .padding(.bottom, 20)
        }
    }
}
