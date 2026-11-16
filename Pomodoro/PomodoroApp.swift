import SwiftUI

@main
struct PomodoroApp: App {
    @StateObject private var store: PomodoroStore
    private let initialTab: AppTab

    init() {
        let directory: URL
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-PomodoroSeedSample") {
            let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("PomodoroPreview", isDirectory: true)
            try? FileManager.default.removeItem(at: tempDir)
            try? FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
            directory = tempDir
        } else {
            directory = (try? PomodoroFiles.liveDirectory()) ?? FileManager.default.temporaryDirectory
        }
        #else
        directory = (try? PomodoroFiles.liveDirectory()) ?? FileManager.default.temporaryDirectory
        #endif

        let createdStore = PomodoroStore(directory: directory)
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-PomodoroSeedSample") {
            createdStore.seedSampleData()
        }
        #endif
        _store = StateObject(wrappedValue: createdStore)
        self.initialTab = Self.parseInitialTab()
    }

    private static func parseInitialTab() -> AppTab {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if let idx = args.firstIndex(of: "-PomodoroInitialTab"), args.indices.contains(idx + 1) {
            switch args[idx + 1] {
            case "stats": return .stats
            case "settings": return .settings
            default: return .focus
            }
        }
        #endif
        return .focus
    }

    var body: some Scene {
        WindowGroup {
            RootView(store: store, initialTab: initialTab)
        }
    }
}
