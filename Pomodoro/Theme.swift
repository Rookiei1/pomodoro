import SwiftUI

enum PomodoroTheme {
    static let background = Color(red: 0.047, green: 0.051, blue: 0.063)
    static let card = Color(red: 0.086, green: 0.094, blue: 0.118)
    static let cardElevated = Color(red: 0.118, green: 0.129, blue: 0.161)
    static let line = Color(red: 0.176, green: 0.192, blue: 0.235)

    static let focusAccent = Color(red: 1.000, green: 0.353, blue: 0.263)
    static let shortBreakAccent = Color(red: 0.306, green: 0.804, blue: 0.518)
    static let longBreakAccent = Color(red: 0.345, green: 0.651, blue: 1.000)

    static let primaryText = Color(red: 0.961, green: 0.965, blue: 0.976)
    static let secondaryText = Color(red: 0.635, green: 0.663, blue: 0.722)
    static let faintText = Color(red: 0.408, green: 0.435, blue: 0.498)

    static func accent(for phase: PomodoroPhase) -> Color {
        switch phase {
        case .focus:
            return focusAccent
        case .shortBreak:
            return shortBreakAccent
        case .longBreak:
            return longBreakAccent
        }
    }
}
