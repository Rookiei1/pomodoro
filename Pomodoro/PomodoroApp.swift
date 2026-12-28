import SwiftUI
import ActivityKit

@MainActor
enum TimerRuntime {
    static let store: PomodoroStore = {
        let directory = (try? PomodoroFiles.liveDirectory()) ?? FileManager.default.temporaryDirectory
        let timer = PomodoroStore(directory: directory)
        timer.onSave = { snapshot in
            if !WidgetBridge.publish(snapshot) {
                print("Cannot refresh the shared widget summary.")
            }
            Task { await synchronizeActivity() }
        }
        return timer
    }()

    static func refresh() {
        _ = WidgetBridge.publish(store.widgetSnapshot())
        Task { await synchronizeActivity() }
    }

    static func synchronizeActivity() async {
        let snapshot = store.widgetSnapshot()
        let activities = Activity<FocusActivity>.activities
        if !snapshot.started {
            for activity in activities { await activity.end(nil, dismissalPolicy: .immediate) }
            return
        }
        let content = ActivityContent(state: snapshot, staleDate: snapshot.deadline)
        if let existing = activities.first {
            await existing.update(content)
        } else if snapshot.deadline != nil && ActivityAuthorizationInfo().areActivitiesEnabled {
            do {
                _ = try Activity<FocusActivity>.request(attributes: FocusActivity(), content: content, pushType: nil)
            } catch {
                // A background launch or device policy can prevent live activities.
                print("Live Activities unavailable for this timer.")
            }
        }
    }
}

@main
struct PomodoroApp: App {
    @StateObject private var store: PomodoroStore
    private let initialTab: AppTab

    init() {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-PomodoroSeedSample") {
            let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            let timer = PomodoroStore(directory: directory)
            timer.seedSampleData()
            if let i = args.firstIndex(of: "-PomodoroSkin"), args.indices.contains(i + 1) {
                timer.selectSkin(args[i + 1])
            }
            _store = StateObject(wrappedValue: timer)
            if let i = args.firstIndex(of: "-PomodoroInitialTab"), args.indices.contains(i + 1) {
                initialTab = AppTab(rawValue: args[i + 1]) ?? .focus
            } else { initialTab = .focus }
            return
        }
        #endif
        _store = StateObject(wrappedValue: TimerRuntime.store)
        initialTab = .focus
    }

    var body: some Scene {
        WindowGroup { RootView(store: store, initialTab: initialTab) }
    }
}
