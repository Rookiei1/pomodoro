import XCTest
@testable import Pomodoro

final class PomodoroStoreTests: XCTestCase {
    private var tempDir: URL!

    override func setUpWithError() throws {
        tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(
            "PomodoroTests-\(UUID().uuidString)",
            isDirectory: true
        )
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        if let tempDir {
            try? FileManager.default.removeItem(at: tempDir)
        }
    }

    func testInitialDefaultsAreCleanFocus25Minutes() {
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        let store = PomodoroStore(directory: tempDir, now: now)

        XCTAssertEqual(store.phase, .focus)
        XCTAssertFalse(store.isRunning)
        XCTAssertEqual(store.remainingSeconds(at: now), 25 * 60)
        XCTAssertEqual(store.progress(at: now), 0.0, accuracy: 0.0001)
        XCTAssertEqual(store.completedFocusInCycle, 0)
        XCTAssertTrue(store.sessions.isEmpty)
    }

    func testWallClockCountdownAndPauseResumeAccuracy() {
        let t0 = Date(timeIntervalSince1970: 1_700_000_000)
        let store = PomodoroStore(directory: tempDir, now: t0)

        store.start(at: t0)
        XCTAssertTrue(store.isRunning)

        // 5 minutes later
        let t1 = t0.addingTimeInterval(300)
        XCTAssertEqual(store.remainingSeconds(at: t1), 20 * 60)
        XCTAssertEqual(store.progress(at: t1), 300.0 / 1500.0, accuracy: 0.001)

        // Pause at t1
        store.pause(at: t1)
        XCTAssertFalse(store.isRunning)
        XCTAssertEqual(store.remainingSeconds(at: t1.addingTimeInterval(600)), 20 * 60)

        // Resume at t2 and check 10 minutes later
        let t2 = t1.addingTimeInterval(600)
        store.start(at: t2)
        let t3 = t2.addingTimeInterval(600)
        XCTAssertEqual(store.remainingSeconds(at: t3), 10 * 60)
    }

    func testCycleTransitionsIntoLongBreakOnFourthPomodoro() {
        var now = Date(timeIntervalSince1970: 1_700_000_000)
        let store = PomodoroStore(directory: tempDir, now: now)
        store.selectedTag = "编程"

        for cycle in 1...3 {
            XCTAssertEqual(store.phase, .focus)
            store.start(at: now)
            now = now.addingTimeInterval(25 * 60)
            store.tick(at: now)

            XCTAssertEqual(store.phase, .shortBreak)
            XCTAssertEqual(store.completedFocusInCycle, cycle)
            XCTAssertEqual(store.sessions.count, cycle)

            // Finish short break
            store.completeCurrentPhase(at: now.addingTimeInterval(5 * 60))
            now = now.addingTimeInterval(5 * 60)
        }

        // 4th focus session -> should transition to longBreak and reset cycle counter to 0
        XCTAssertEqual(store.phase, .focus)
        store.start(at: now)
        now = now.addingTimeInterval(25 * 60)
        store.tick(at: now)

        XCTAssertEqual(store.phase, .longBreak)
        XCTAssertEqual(store.completedFocusInCycle, 0)
        XCTAssertEqual(store.sessions.count, 4)
        XCTAssertEqual(store.sessions.first?.tag, "编程")
        XCTAssertEqual(store.sessions.first?.durationMinutes, 25)
    }

    func testPersistenceReloadAndExpiredTimerReconciliation() {
        let t0 = Date(timeIntervalSince1970: 1_700_000_000)
        let store1 = PomodoroStore(directory: tempDir, now: t0)
        store1.selectedTag = "阅读"
        store1.start(at: t0)

        // Reopen app 30 minutes later (after the 25-minute focus ended while app was closed)
        let tLater = t0.addingTimeInterval(30 * 60)
        let store2 = PomodoroStore(directory: tempDir, now: tLater)

        XCTAssertEqual(store2.phase, .shortBreak)
        XCTAssertFalse(store2.isRunning)
        XCTAssertEqual(store2.sessions.count, 1)
        XCTAssertEqual(store2.sessions.first?.tag, "阅读")
    }

    func testSummaryAndStreakCalculation() {
        let now = Date(timeIntervalSince1970: 1_700_050_000)
        let store = PomodoroStore(directory: tempDir, now: now)
        store.seedSampleData(at: now)

        let summary = store.summary(at: now)
        XCTAssertEqual(summary.todayCount, 2)
        XCTAssertEqual(summary.todayMinutes, 50)
        XCTAssertEqual(summary.totalCount, 11)
        XCTAssertEqual(summary.totalMinutes, 275)
        XCTAssertEqual(summary.streakDays, 6)
        XCTAssertEqual(summary.last7Days.count, 7)
    }
}
