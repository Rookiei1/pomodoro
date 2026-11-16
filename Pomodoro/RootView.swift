import SwiftUI

enum AppTab: String, Hashable {
    case focus
    case stats
    case settings
}

struct RootView: View {
    @ObservedObject var store: PomodoroStore
    @State private var tab: AppTab
    @Environment(\.scenePhase) private var scenePhase

    init(store: PomodoroStore, initialTab: AppTab = .focus) {
        self.store = store
        _tab = State(initialValue: initialTab)
    }

    var body: some View {
        Group {
            switch tab {
            case .focus:
                FocusTimerView(store: store)
            case .stats:
                StatsHistoryView(store: store)
            case .settings:
                SettingsView(store: store)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            PomodoroTabBar(tab: $tab, activePhase: store.phase)
                .padding(.horizontal, 24)
                .padding(.top, 8)
                .padding(.bottom, 6)
                .background(PomodoroTheme.background)
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(PomodoroTheme.line.opacity(0.6))
                        .frame(height: 0.5)
                }
        }
        .background(PomodoroTheme.background.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                store.tick(at: Date())
            }
        }
    }
}

struct PomodoroTabBar: View {
    @Binding var tab: AppTab
    var activePhase: PomodoroPhase

    var body: some View {
        HStack(spacing: 0) {
            tabButton(.focus, title: "专注", symbol: "timer")
            tabButton(.stats, title: "统计", symbol: "chart.bar.xaxis")
            tabButton(.settings, title: "设置", symbol: "slider.horizontal.3")
        }
    }

    private func tabButton(_ item: AppTab, title: String, symbol: String) -> some View {
        let selected = (tab == item)
        let accent = PomodoroTheme.accent(for: activePhase)
        return Button {
            tab = item
        } label: {
            VStack(spacing: 5) {
                Image(systemName: symbol)
                    .font(.system(size: 20, weight: selected ? .semibold : .regular))
                    .frame(height: 24)
                    .overlay(alignment: .topTrailing) {
                        if selected {
                            Circle()
                                .fill(accent)
                                .frame(width: 5, height: 5)
                                .offset(x: 7, y: -2)
                        }
                    }
                Text(title)
                    .font(.caption2.weight(selected ? .semibold : .medium))
            }
            .foregroundStyle(selected ? PomodoroTheme.primaryText : PomodoroTheme.faintText)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 50)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("tab-\(item.rawValue)")
    }
}
