import Foundation
import UIKit
import UserNotifications

enum PomodoroFeedback {
    private static let notificationID = "com.rookiei1.pomodoro.phase-end"

    static func requestNotificationPermissionIfNeeded() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            if settings.authorizationStatus == .notDetermined {
                UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
            }
        }
    }

    static func schedulePhaseEndNotification(phase: PomodoroPhase, tag: String, targetEnd: Date, enabled: Bool) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [notificationID])
        guard enabled else { return }

        let interval = targetEnd.timeIntervalSinceNow
        guard interval > 1 else { return }

        let content = UNMutableNotificationContent()
        switch phase {
        case .focus:
            content.title = "专注完成"
            content.body = "「\(tag)」专注时段已完成，起来休息一下吧。"
        case .shortBreak:
            content.title = "短休结束"
            content.body = "休息结束，准备开始下一轮专注。"
        case .longBreak:
            content.title = "长休结束"
            content.body = "状态已恢复，随时开启新一轮番茄。"
        }
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        let request = UNNotificationRequest(identifier: notificationID, content: content, trigger: trigger)
        center.add(request, withCompletionHandler: nil)
    }

    static func cancelPendingNotification() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [notificationID])
    }

    static func triggerSelectionHaptic(enabled: Bool) {
        guard enabled else { return }
        DispatchQueue.main.async {
            let generator = UIImpactFeedbackGenerator(style: .light)
            generator.impactOccurred()
        }
    }

    static func triggerCompletionHaptic(enabled: Bool) {
        guard enabled else { return }
        DispatchQueue.main.async {
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.success)
        }
    }

    static func updateIdleTimer(isRunning: Bool, keepAwake: Bool) {
        DispatchQueue.main.async {
            UIApplication.shared.isIdleTimerDisabled = isRunning && keepAwake
        }
    }
}
