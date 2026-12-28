import Foundation
import ActivityKit
import AppIntents
import Security
import WidgetKit

struct FocusActivity: ActivityAttributes {
    typealias ContentState = TimerSnapshot
}

enum WidgetBridge {
    // Keychain Sharing is limited to the two targets with this precise group.
    private static var query: [String: Any] {
        var fields: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "com.rookiei1.pomodoro.widget",
            kSecAttrAccount as String: "summary-v1"
        ]
        if let group = Bundle.main.object(forInfoDictionaryKey: "TimelineAccessGroup") as? String,
           !group.hasPrefix("$"), !group.hasPrefix("com.") {
            fields[kSecAttrAccessGroup as String] = group
        }
        return fields
    }

    static func read() -> TimerSnapshot? {
        var request = query
        request[kSecReturnData as String] = true
        var value: CFTypeRef?
        guard SecItemCopyMatching(request as CFDictionary, &value) == errSecSuccess,
              let data = value as? Data else { return nil }
        return try? JSONDecoder().decode(TimerSnapshot.self, from: data)
    }

    static func publish(_ snapshot: TimerSnapshot) -> Bool {
        guard let data = try? JSONEncoder().encode(snapshot) else { return false }
        let changes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]
        var status = SecItemUpdate(query as CFDictionary, changes as CFDictionary)
        if status == errSecItemNotFound {
            let item = query.merging(changes) { _, new in new }
            status = SecItemAdd(item as CFDictionary, nil)
        }
        if status == errSecSuccess {
            WidgetCenter.shared.reloadAllTimelines()
            if #available(iOS 18.0, *) {
                ControlCenter.shared.reloadControls(ofKind: "PomodoroControl")
            }
        }
        return status == errSecSuccess
    }
}

// LiveActivityIntent always executes in the containing app. Widget views are
// read-only, even when the user taps a button with the phone locked.
struct TogglePomodoro: LiveActivityIntent {
    static var title: LocalizedStringResource = "开始或暂停番茄钟"
    static var openAppWhenRun: Bool = false

    @MainActor
    func perform() async throws -> some IntentResult {
        #if !WIDGET_EXTENSION
        let timer = TimerRuntime.store
        let now = Date()
        timer.tick(at: now)
        timer.toggle(at: now)
        await TimerRuntime.synchronizeActivity()
        #endif
        return .result()
    }
}
