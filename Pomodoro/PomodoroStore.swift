import Combine
import Foundation

private struct PersistedPomodoroState: Codable {
    var version: Int
    var skin: String?
    var activeDuration: Int?
    var phase: PomodoroPhase
    var isRunning: Bool
    var phaseStartedAt: Date?
    var targetEndAt: Date?
    var pausedRemainingSeconds: Int
    var completedFocusInCycle: Int
    var selectedTag: String
    var settings: PomodoroSettings
    var sessions: [CompletedSession]
}

enum PomodoroFiles {
    static func liveDirectory() throws -> URL {
        let base = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let directory = base.appendingPathComponent("Pomodoro", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }
}

final class PomodoroStore: ObservableObject {
    @Published private(set) var skin = "tomato"
    @Published private(set) var activeDuration: Int?
    var onSave: ((TimerSnapshot) -> Void)?
    private var restoring = false
    private var reconciling = false

    func selectSkin(_ id: String) {
        guard id != skin else { return }
        skin = id
        save()
    }

    func widgetSnapshot(at now: Date = Date(), calendar: Calendar = .current) -> TimerSnapshot {
        let stats = summary(at: now, calendar: calendar)
        return TimerSnapshot(
            skin: skin, phase: phase, deadline: targetEndAt,
            seconds: pausedRemainingSeconds, duration: totalPhaseSeconds,
            started: phaseStartedAt != nil, completed: completedFocusInCycle,
            interval: settings.longBreakInterval, focus: settings.durationSeconds(for: .focus),
            shortRest: settings.durationSeconds(for: .shortBreak),
            longRest: settings.durationSeconds(for: .longBreak),
            autoBreak: settings.autoStartBreaks, autoFocus: settings.autoStartFocus,
            day: calendar.startOfDay(for: now), minutes: stats.last7Days.map(\.minutes),
            count: stats.todayCount, streak: stats.streakDays
        )
    }

    @Published private(set) var phase: PomodoroPhase
    @Published private(set) var isRunning: Bool
    @Published private(set) var phaseStartedAt: Date?
    @Published private(set) var targetEndAt: Date?
    @Published private(set) var pausedRemainingSeconds: Int
    @Published private(set) var completedFocusInCycle: Int
    @Published var selectedTag: String {
        didSet {
            if selectedTag.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                selectedTag = "深度工作"
            }
            save()
        }
    }
    @Published private(set) var settings: PomodoroSettings
    @Published private(set) var sessions: [CompletedSession]
    @Published private(set) var lastSaveFailed = false

    let directory: URL
    private let fileURL: URL

    private static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .millisecondsSince1970
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }()

    private static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .millisecondsSince1970
        return decoder
    }()

    init(directory: URL, now: Date = Date()) {
        self.directory = directory
        self.fileURL = directory.appendingPathComponent("pomodoro_state.json")
        let defaultSettings = PomodoroSettings()
        self.phase = .focus
        self.isRunning = false
        self.phaseStartedAt = nil
        self.targetEndAt = nil
        self.pausedRemainingSeconds = defaultSettings.durationSeconds(for: .focus)
        self.completedFocusInCycle = 0
        self.selectedTag = "深度工作"
        self.settings = defaultSettings
        self.sessions = []

        if FileManager.default.fileExists(atPath: fileURL.path) {
            if !load() {
                preserveUnreadableFile()
                save()
            } else {
                tick(at: now)
            }
        } else {
            save()
        }
    }

    var totalPhaseSeconds: Int {
        activeDuration ?? settings.durationSeconds(for: phase)
    }

    func remainingSeconds(at now: Date) -> Int {
        guard isRunning, let targetEndAt else {
            return max(0, pausedRemainingSeconds)
        }
        let delta = targetEndAt.timeIntervalSince(now)
        if delta <= 0 {
            return 0
        }
        return Int(ceil(delta))
    }

    func progress(at now: Date) -> Double {
        let total = Double(max(1, totalPhaseSeconds))
        let rem = Double(remainingSeconds(at: now))
        let elapsed = max(0.0, min(total, total - rem))
        return elapsed / total
    }

    func start(at now: Date = Date()) {
        guard !isRunning else { return }
        let remaining = max(1, pausedRemainingSeconds)
        if phaseStartedAt == nil {
            activeDuration = totalPhaseSeconds
            phaseStartedAt = now
        }
        let end = now.addingTimeInterval(TimeInterval(remaining))
        targetEndAt = end
        isRunning = true
        save()
        if !reconciling { refreshNotification() }
        guard !reconciling else { return }
        PomodoroFeedback.triggerSelectionHaptic(enabled: settings.hapticsEnabled)
        PomodoroFeedback.updateIdleTimer(isRunning: true, keepAwake: settings.keepScreenAwake)
    }

    func refreshNotification() {
        guard let end = targetEndAt, isRunning else { return }
        PomodoroFeedback.schedulePhaseEndNotification(
            phase: phase, tag: selectedTag, targetEnd: end, enabled: settings.notificationsEnabled
        )
    }

    func pause(at now: Date = Date()) {
        guard isRunning else { return }
        guard remainingSeconds(at: now) > 0 else { tick(at: now); return }
        pausedRemainingSeconds = remainingSeconds(at: now)
        targetEndAt = nil
        isRunning = false
        save()
        PomodoroFeedback.cancelPendingNotification()
        PomodoroFeedback.triggerSelectionHaptic(enabled: settings.hapticsEnabled)
        PomodoroFeedback.updateIdleTimer(isRunning: false, keepAwake: settings.keepScreenAwake)
    }

    func toggle(at now: Date = Date()) {
        if isRunning {
            pause(at: now)
        } else {
            start(at: now)
        }
    }

    func resetCurrentPhase(at now: Date = Date()) {
        let _ = now
        isRunning = false
        phaseStartedAt = nil
        activeDuration = nil
        targetEndAt = nil
        pausedRemainingSeconds = settings.durationSeconds(for: phase)
        save()
        PomodoroFeedback.cancelPendingNotification()
        PomodoroFeedback.triggerSelectionHaptic(enabled: settings.hapticsEnabled)
        PomodoroFeedback.updateIdleTimer(isRunning: false, keepAwake: settings.keepScreenAwake)
    }

    func selectPhase(_ newPhase: PomodoroPhase, at now: Date = Date()) {
        let _ = now
        isRunning = false
        phase = newPhase
        phaseStartedAt = nil
        activeDuration = nil
        targetEndAt = nil
        pausedRemainingSeconds = settings.durationSeconds(for: newPhase)
        save()
        PomodoroFeedback.cancelPendingNotification()
        PomodoroFeedback.triggerSelectionHaptic(enabled: settings.hapticsEnabled)
        PomodoroFeedback.updateIdleTimer(isRunning: false, keepAwake: settings.keepScreenAwake)
    }

    func skipPhase(at now: Date = Date()) {
        advanceToNextPhase(at: now, recordFocusSession: false)
    }

    func completeCurrentPhase(at now: Date = Date()) {
        advanceToNextPhase(at: now, recordFocusSession: true)
    }

    func tick(at now: Date = Date()) {
        guard isRunning, let deadline = targetEndAt, deadline <= now else { return }
        reconciling = true
        while isRunning, let end = targetEndAt, end <= now {
            completeCurrentPhase(at: end)
        }
        reconciling = false
        save()
        PomodoroFeedback.cancelPendingNotification()
        refreshNotification()
        PomodoroFeedback.triggerCompletionHaptic(enabled: settings.hapticsEnabled)
        PomodoroFeedback.updateIdleTimer(isRunning: isRunning, keepAwake: settings.keepScreenAwake)
    }

    func updateSettings(_ newSettings: PomodoroSettings, at now: Date = Date()) {
        var clamped = newSettings
        clamped.clamp()
        let changesNotification = settings.notificationsEnabled != clamped.notificationsEnabled
        settings = clamped
        if phaseStartedAt == nil {
            pausedRemainingSeconds = clamped.durationSeconds(for: phase)

        }
        if completedFocusInCycle >= clamped.longBreakInterval {
            completedFocusInCycle = clamped.longBreakInterval - 1
        }
        save()
        PomodoroFeedback.updateIdleTimer(isRunning: isRunning, keepAwake: clamped.keepScreenAwake)
        if changesNotification { refreshNotification() }
    }

    func applyPreset(focus: Int, shortBreak: Int, longBreak: Int, at now: Date = Date()) {
        var updated = settings
        updated.focusMinutes = focus
        updated.shortBreakMinutes = shortBreak
        updated.longBreakMinutes = longBreak
        updateSettings(updated, at: now)
    }

    func deleteSession(id: UUID) {
        sessions.removeAll { $0.id == id }
        save()
    }

    func clearHistory() {
        sessions.removeAll()
        completedFocusInCycle = 0
        save()
    }

    func summary(at now: Date = Date(), calendar: Calendar = .current) -> FocusSummary {
        let focusSessions = sessions.filter { $0.phase == .focus }
        let todayKey = PomodoroFormat.dayKey(for: now, calendar: calendar)

        var minutesByDay: [String: Int] = [:]
        var countByDay: [String: Int] = [:]

        for session in focusSessions {
            let key = PomodoroFormat.dayKey(for: session.endedAt, calendar: calendar)
            let mins = session.durationMinutes
            minutesByDay[key, default: 0] += mins
            countByDay[key, default: 0] += 1
        }

        let todayCount = countByDay[todayKey, default: 0]
        let todayMinutes = minutesByDay[todayKey, default: 0]
        let totalCount = focusSessions.count
        let totalMinutes = focusSessions.reduce(0) { $0 + $1.durationMinutes }

        // Calculate consecutive days streak (counting from today or yesterday if today is 0 so far)
        var streak = 0
        let startOfToday = calendar.startOfDay(for: now)
        var probeDate = startOfToday
        if countByDay[todayKey, default: 0] == 0,
           let yesterday = calendar.date(byAdding: .day, value: -1, to: startOfToday) {
            let yesterdayKey = PomodoroFormat.dayKey(for: yesterday, calendar: calendar)
            if countByDay[yesterdayKey, default: 0] > 0 {
                probeDate = yesterday
            }
        }
        while true {
            let key = PomodoroFormat.dayKey(for: probeDate, calendar: calendar)
            if countByDay[key, default: 0] > 0 {
                streak += 1
                guard let prev = calendar.date(byAdding: .day, value: -1, to: probeDate) else { break }
                probeDate = prev
            } else {
                break
            }
        }

        var points: [DailyFocusPoint] = []
        for offset in stride(from: 6, through: 0, by: -1) {
            let dayDate = calendar.date(byAdding: .day, value: -offset, to: startOfToday) ?? startOfToday
            let key = PomodoroFormat.dayKey(for: dayDate, calendar: calendar)
            points.append(
                DailyFocusPoint(
                    dayKey: key,
                    weekdayLabel: offset == 0 ? "今" : PomodoroFormat.shortWeekday(for: dayDate, calendar: calendar),
                    minutes: minutesByDay[key, default: 0],
                    count: countByDay[key, default: 0],
                    isToday: offset == 0
                )
            )
        }

        return FocusSummary(
            todayCount: todayCount,
            todayMinutes: todayMinutes,
            totalCount: totalCount,
            totalMinutes: totalMinutes,
            streakDays: streak,
            last7Days: points
        )
    }

    func exportJSONData() throws -> Data {
        try Self.encoder.encode(snapshot())
    }

    func seedSampleData(at now: Date = Date()) {
        guard sessions.isEmpty else { return }
        let cal = Calendar.current
        let sampleSpecs: [(dayOffset: Int, tag: String, minutes: Int, hour: Int)] = [
            (-5, "阅读", 25, 10),
            (-4, "深度工作", 25, 9),
            (-4, "编程", 25, 14),
            (-3, "学习", 25, 11),
            (-2, "深度工作", 25, 10),
            (-2, "写作", 25, 16),
            (-1, "编程", 25, 9),
            (-1, "深度工作", 25, 11),
            (-1, "阅读", 25, 15),
            (0, "深度工作", 25, 9),
            (0, "编程", 25, 10)
        ]
        var seeded: [CompletedSession] = []
        for spec in sampleSpecs {
            let baseDay = cal.date(byAdding: .day, value: spec.dayOffset, to: cal.startOfDay(for: now)) ?? now
            let ended = cal.date(byAdding: .hour, value: spec.hour, to: baseDay) ?? now
            let duration = spec.minutes * 60
            let started = ended.addingTimeInterval(TimeInterval(-duration))
            seeded.append(
                CompletedSession(
                    id: UUID(),
                    phase: .focus,
                    tag: spec.tag,
                    durationSeconds: duration,
                    startedAt: started,
                    endedAt: ended
                )
            )
        }
        sessions = seeded.sorted { $0.endedAt > $1.endedAt }
        completedFocusInCycle = 2
        pausedRemainingSeconds = 18 * 60 + 42
        phaseStartedAt = now.addingTimeInterval(-378)
        save()
    }

    private func advanceToNextPhase(at now: Date, recordFocusSession: Bool) {
        if !reconciling { PomodoroFeedback.cancelPendingNotification() }

        if recordFocusSession && phase == .focus {
            let fullDuration = totalPhaseSeconds
            let started = phaseStartedAt ?? now.addingTimeInterval(TimeInterval(-fullDuration))
            let session = CompletedSession(
                id: UUID(),
                phase: .focus,
                tag: selectedTag,
                durationSeconds: fullDuration,
                startedAt: started,
                endedAt: now
            )
            sessions.insert(session, at: 0)
        }
        let nextPhase = phase.next(
            completed: &completedFocusInCycle, interval: settings.longBreakInterval, finished: recordFocusSession
        )
        phase = nextPhase
        isRunning = false
        phaseStartedAt = nil
        activeDuration = nil
        targetEndAt = nil
        pausedRemainingSeconds = settings.durationSeconds(for: nextPhase)

        let shouldAutoStart = (nextPhase == .focus) ? settings.autoStartFocus : settings.autoStartBreaks
        if shouldAutoStart {
            start(at: now)
        } else {
            save()
            guard !reconciling else { return }
            PomodoroFeedback.updateIdleTimer(isRunning: false, keepAwake: settings.keepScreenAwake)
        }
    }

    private func snapshot() -> PersistedPomodoroState {
        PersistedPomodoroState(
            version: 1, skin: skin, activeDuration: activeDuration,
            phase: phase,
            isRunning: isRunning,
            phaseStartedAt: phaseStartedAt,
            targetEndAt: targetEndAt,
            pausedRemainingSeconds: pausedRemainingSeconds,
            completedFocusInCycle: completedFocusInCycle,
            selectedTag: selectedTag,
            settings: settings,
            sessions: sessions
        )
    }

    private func load() -> Bool {
        guard let data = try? Data(contentsOf: fileURL),
              let state = try? Self.decoder.decode(PersistedPomodoroState.self, from: data),
              state.version == 1
        else {
            return false
        }
        restoring = true
        defer { restoring = false }
        var loadedSettings = state.settings
        loadedSettings.clamp()
        skin = state.skin ?? "tomato"
        activeDuration = state.phaseStartedAt == nil ? nil : state.activeDuration ?? loadedSettings.durationSeconds(for: state.phase)
        phase = state.phase
        isRunning = state.isRunning && state.targetEndAt != nil
        phaseStartedAt = state.phaseStartedAt
        targetEndAt = state.targetEndAt
        pausedRemainingSeconds = max(1, state.pausedRemainingSeconds)
        completedFocusInCycle = max(0, min(loadedSettings.longBreakInterval - 1, state.completedFocusInCycle))
        selectedTag = state.selectedTag.isEmpty ? "深度工作" : state.selectedTag
        settings = loadedSettings
        sessions = state.sessions
        return true
    }

    private func save() {
        guard !restoring, !reconciling else { return }
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try Self.encoder.encode(snapshot()).write(to: fileURL, options: .atomic)
            lastSaveFailed = false
            onSave?(widgetSnapshot())
        } catch {
            lastSaveFailed = true
        }
    }

    private func preserveUnreadableFile() {
        let destination = directory.appendingPathComponent("pomodoro_state.unreadable.json")
        try? FileManager.default.removeItem(at: destination)
        try? FileManager.default.moveItem(at: fileURL, to: destination)
    }
}
