import Foundation

// A widget gets this bounded summary only. Session history and the tag stay
// in Application Support, and only the app process may mutate the timer.
struct TimerSnapshot: Codable, Hashable {
    var skin = "tomato"
    var phase = PomodoroPhase.focus
    var deadline: Date?
    var seconds = 1500
    var duration = 1500
    var started = false
    var completed = 0
    var interval = 4
    var focus = 1500
    var shortRest = 300
    var longRest = 900
    var autoBreak = false
    var autoFocus = false
    var day = Calendar.current.startOfDay(for: Date())
    var minutes = [Int](repeating: 0, count: 7)
    var count = 0
    var streak = 0

    var today: Int { minutes.last ?? 0 }

    mutating func rollover(at date: Date, calendar: Calendar) {
        let start = calendar.startOfDay(for: date)
        guard let n = calendar.dateComponents([.day], from: day, to: start).day, n > 0 else { return }
        if n > 1 || count == 0 { streak = 0 }
        minutes = Array(minutes.dropFirst(n)) + [Int](repeating: 0, count: min(n, 7))
        count = 0
        day = start
    }

    // The OS can suspend the app through a deadline. Project the same
    // transition for WidgetKit without ever recording a synthetic session.
    func projected(at date: Date, calendar: Calendar = .current) -> Self {
        var value = self
        while let end = value.deadline, end <= date {
            value.rollover(at: end, calendar: calendar)
            if value.phase == .focus {
                if value.count == 0 { value.streak += 1 }
                value.count += 1
                value.minutes[6] += value.duration / 60
            }
            value.phase = value.phase.next(completed: &value.completed, interval: value.interval, finished: true)
            switch value.phase {
            case .focus: value.duration = value.focus
            case .shortBreak: value.duration = value.shortRest
            case .longBreak: value.duration = value.longRest
            }
            value.seconds = value.duration
            value.started = value.phase == .focus ? value.autoFocus : value.autoBreak
            value.deadline = value.started ? end.addingTimeInterval(Double(value.duration)) : nil
        }
        value.rollover(at: date, calendar: calendar)
        return value
    }
}

extension PomodoroPhase {
    func next(completed: inout Int, interval: Int, finished: Bool) -> Self {
        guard self == .focus else { return .focus }
        if finished { completed += 1 }
        if completed >= interval {
            completed = 0
            return .longBreak
        }
        return .shortBreak
    }
}
