//
//  NotificationScheduler.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 25/10/2026.
//

import UserNotifications

/// Schedules local notifications that remind the user the day before an assessment is due.
enum NotificationScheduler {
    /// Asks the user for notification permission. Returns whether it was granted.
    static func requestPermission() async -> Bool {
        let center = UNUserNotificationCenter.current()
        return (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }
    
    /// Asks for permission only if the user has never been asked, so it is safe to call after every import.
    /// Returns whether notifications are allowed afterwards.
    static func requestPermissionIfNeeded() async -> Bool {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        switch settings.authorizationStatus {
        case .notDetermined:
            return await requestPermission()
        case .authorized, .provisional, .ephemeral:
            return true
        default:
            return false
        }
    }
    
    /// One pending notification: when it fires and what it says.
    struct Reminder {
        let id: String
        let fireDate: Date
        let title: String
        let body: String
    }

    /// Builds a reminder for every unmarked assessment, set for 10:00 the day before it is due.
    /// Reminders that would fire in the past are skipped.
    static func reminders(for courses: [Course]) -> [Reminder] {
        let cal = Calendar.current
        var result: [Reminder] = []

        for course in courses {
            for item in course.assessments where !item.isDone {
                guard let dayBefore = cal.date(byAdding: .day, value: -1, to: item.dueDate),
                      let fire = cal.date(bySettingHour: 10, minute: 0, second: 0, of: dayBefore),
                      fire > .now
                else { continue }

                result.append(Reminder(
                    id: "due-\(course.courseCode)-\(item.title)-\(item.dueDate.timeIntervalSince1970)",
                    fireDate: fire,
                    title: "\(item.title) is due tomorrow",
                    body: item.isPassFail
                        ? "\(course.courseCode) · pass/fail"
                        : "\(course.courseCode) · \(item.weight.formatted(.number.precision(.fractionLength(0...1))))% of your grade"
                ))
            }
        }
        return result
    }

    /// Clears all pending notifications and schedules the soonest 60 reminders
    /// (iOS allows at most 64 pending local notifications).
    static func reschedule(courses: [Course]) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let ours = pending.map(\.identifier).filter { $0.hasPrefix("due-") }
        center.removePendingNotificationRequests(withIdentifiers: ours)

        let upcoming = reminders(for: courses)
            .sorted { $0.fireDate < $1.fireDate }
            .prefix(60)

        for reminder in upcoming {
            let content = UNMutableNotificationContent()
            content.title = reminder.title
            content.body = reminder.body
            content.sound = .default

            let parts = Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute], from: reminder.fireDate)
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            // A single failed request shouldn't stop the remaining reminders from scheduling.
            try? await center.add(UNNotificationRequest(identifier: reminder.id,
                                                  content: content, trigger: trigger))
        }
    }
}

