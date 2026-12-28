import XCTest
@testable import Pomodoro

final class WidgetStateTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 1_700_000_000)
    private var directory: URL!

    override func setUp() {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: directory)
    }

    func testMigrationAndPrivateWidgetPayload() throws {
        let store = PomodoroStore(directory: directory, now: start)
        store.selectedTag = "private-task"
        store.completeCurrentPhase(at: start)
        store.selectSkin("bunny")
        let reloaded = PomodoroStore(directory: directory, now: start)
        XCTAssertEqual(reloaded.skin, "bunny")
        XCTAssertEqual(reloaded.sessions.first?.tag, "private-task")
        let snapshot = reloaded.widgetSnapshot(at: start)
        let bytes = try JSONEncoder().encode(snapshot)
        XCTAssertLessThan(bytes.count, 1500)
        XCTAssertFalse(String(decoding: bytes, as: UTF8.self).contains("private-task"))
        XCTAssertEqual(try JSONDecoder().decode(TimerSnapshot.self, from: bytes), snapshot)
        var old = try XCTUnwrap(JSONSerialization.jsonObject(with: reloaded.exportJSONData()) as? [String: Any])
        old.removeValue(forKey: "skin")
        try JSONSerialization.data(withJSONObject: old).write(to: directory.appendingPathComponent("pomodoro_state.json"))
        let migrated = PomodoroStore(directory: directory, now: start)
        XCTAssertEqual(migrated.skin, "tomato")
        XCTAssertEqual(migrated.sessions, store.sessions)
        XCTAssertEqual(migrated.selectedTag, "private-task")
    }

    func testForecastMatchesReopenedAppAcrossMidnightAndLongRest() {
        let store = PomodoroStore(directory: directory, now: start)
        var settings = store.settings
        settings.autoStartBreaks = true
        settings.autoStartFocus = true
        settings.notificationsEnabled = false
        settings.hapticsEnabled = false
        store.updateSettings(settings)
        let late = Calendar.current.startOfDay(for: start).addingTimeInterval(-1600)
        store.start(at: late)
        let snapshot = store.widgetSnapshot(at: late)
        for minutes in [25, 30, 115, 125, 130, 170] {
            let now = late.addingTimeInterval(Double(minutes * 60))
            let expected = snapshot.projected(at: now)
            let actual = PomodoroStore(directory: directory, now: now).widgetSnapshot(at: now)
            XCTAssertEqual(actual, expected)
            if minutes == 115 { XCTAssertEqual(actual.phase, .longBreak) }
        }
    }

    func testPauseAndDurationEditsPreserveOngoingSession() {
        let store = PomodoroStore(directory: directory, now: start)
        store.start(at: start)
        store.pause(at: start.addingTimeInterval(10))
        store.applyPreset(focus: 45, shortBreak: 10, longBreak: 20)
        let snapshot = store.widgetSnapshot(at: start)
        XCTAssertNil(snapshot.deadline)
        XCTAssertEqual(snapshot.duration, 1500)
        XCTAssertEqual(snapshot.seconds, 1490)
        XCTAssertEqual(snapshot.projected(at: start.addingTimeInterval(2000)).phase, .focus)
        store.start(at: start.addingTimeInterval(100))
        store.tick(at: start.addingTimeInterval(1590))
        XCTAssertEqual(store.sessions.first?.durationMinutes, 25)
        XCTAssertEqual(store.totalPhaseSeconds, 600)
        store.skipPhase()
        XCTAssertEqual(store.totalPhaseSeconds, 2700)
    }

    func testSkipAndResetNeverCountAsFocus() {
        let store = PomodoroStore(directory: directory, now: start)
        store.start(at: start)
        store.resetCurrentPhase()
        store.skipPhase()
        let state = store.widgetSnapshot(at: start)
        XCTAssertFalse(state.started)
        XCTAssertEqual(state.phase, .shortBreak)
        XCTAssertEqual(state.count, 0)
        XCTAssertEqual(state.completed, 0)
    }
}
