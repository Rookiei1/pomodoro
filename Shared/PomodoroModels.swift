import Foundation

enum PomodoroPhase: String, Codable, CaseIterable, Identifiable {
    case focus
    case shortBreak
    case longBreak

    var id: String { rawValue }

    var title: String {
        switch self {
        case .focus:
            return "专注"
        case .shortBreak:
            return "短休"
        case .longBreak:
            return "长休"
        }
    }

    var subtitle: String {
        switch self {
        case .focus:
            return "全身心投入当前一件事"
        case .shortBreak:
            return "起身活动、放松眼睛"
        case .longBreak:
            return "完成一轮番茄，深度恢复精力"
        }
    }

    var symbolName: String {
        switch self {
        case .focus:
            return "flame.fill"
        case .shortBreak:
            return "cup.and.saucer.fill"
        case .longBreak:
            return "leaf.fill"
        }
    }
}

struct PomodoroSettings: Codable, Equatable {
    var focusMinutes: Int = 25
    var shortBreakMinutes: Int = 5
    var longBreakMinutes: Int = 15
    var longBreakInterval: Int = 4
    var autoStartBreaks: Bool = false
    var autoStartFocus: Bool = false
    var notificationsEnabled: Bool = true
    var hapticsEnabled: Bool = true
    var keepScreenAwake: Bool = true

    func durationSeconds(for phase: PomodoroPhase) -> Int {
        switch phase {
        case .focus:
            return max(1, focusMinutes) * 60
        case .shortBreak:
            return max(1, shortBreakMinutes) * 60
        case .longBreak:
            return max(1, longBreakMinutes) * 60
        }
    }

    mutating func clamp() {
        focusMinutes = min(90, max(5, focusMinutes))
        shortBreakMinutes = min(30, max(1, shortBreakMinutes))
        longBreakMinutes = min(60, max(5, longBreakMinutes))
        longBreakInterval = min(8, max(2, longBreakInterval))
    }
}

struct CompletedSession: Codable, Equatable, Identifiable {
    var id: UUID
    var phase: PomodoroPhase
    var tag: String
    var durationSeconds: Int
    var startedAt: Date
    var endedAt: Date

    var durationMinutes: Int {
        max(1, Int((Double(durationSeconds) / 60.0).rounded()))
    }
}

struct DailyFocusPoint: Equatable, Identifiable {
    var id: String { dayKey }
    var dayKey: String
    var weekdayLabel: String
    var minutes: Int
    var count: Int
    var isToday: Bool
}

struct FocusSummary: Equatable {
    var todayCount: Int
    var todayMinutes: Int
    var totalCount: Int
    var totalMinutes: Int
    var streakDays: Int
    var last7Days: [DailyFocusPoint]
}

enum PomodoroFormat {
    static let presetTags: [String] = ["深度工作", "阅读", "学习", "编程", "写作", "冥想"]

    static func clockString(seconds: Int) -> String {
        let clamped = max(0, seconds)
        let mins = clamped / 60
        let secs = clamped % 60
        return String(format: "%02d:%02d", mins, secs)
    }

    static func durationText(seconds: Int) -> String {
        let mins = max(1, Int((Double(max(0, seconds)) / 60.0).rounded()))
        if mins >= 60 {
            let h = mins / 60
            let m = mins % 60
            return m == 0 ? "\(h) 小时" : "\(h) 小时 \(m) 分钟"
        }
        return "\(mins) 分钟"
    }

    static func dayKey(for date: Date, calendar: Calendar = .current) -> String {
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        let y = comps.year ?? 2026
        let m = comps.month ?? 1
        let d = comps.day ?? 1
        return String(format: "%04d-%02d-%02d", y, m, d)
    }

    static func shortWeekday(for date: Date, calendar: Calendar = .current) -> String {
        let weekday = calendar.component(.weekday, from: date)
        switch weekday {
        case 1: return "日"
        case 2: return "一"
        case 3: return "二"
        case 4: return "三"
        case 5: return "四"
        case 6: return "五"
        case 7: return "六"
        default: return ""
        }
    }

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "MM-dd HH:mm"
        return formatter
    }()

    static func sessionTimestamp(_ date: Date) -> String {
        timeFormatter.string(from: date)
    }
}
