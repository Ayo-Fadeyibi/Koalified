//
//  NotificationScheduler.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 25/10/2026.
//

import UserNotifications

// Schedules local notifications for upcoming assessments and classes, following the Notifications settings.
enum NotificationScheduler {
    // Asks the user for notification permission. Returns whether it was granted.
    static func requestPermission() async -> Bool {
        let center = UNUserNotificationCenter.current()
        return (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }
    
    // Asks for permission only if the user has never been asked, so it is safe to call after every import. Returns whether notifications are allowed afterwards.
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
    
    // One pending notification: when it fires and what it says.
    struct Reminder {
        let id: String
        let fireDate: Date
        let title: String
        let body: String
    }

    /// Which kind of reminder a pending notification is, from its identifier prefix.
    private static let prefixes = ["due-", "class-"]

    /// How far ahead class reminders are scheduled, so they don't crowd out assessment reminders.
    private static let classHorizonDays = 7

    // Builds a reminder for every unmarked assessment, set for 10:00 the chosen number of days before it is due (see Notifications settings). Reminders that would fire in the past are skipped.
    static func reminders(for courses: [Course],
                          daysBefore: Int = AppSettings.assessmentReminderDays,
                          hidesDetails: Bool = AppSettings.hideNotificationDetails) -> [Reminder] {
        let cal = Calendar.current
        var result: [Reminder] = []

        for course in courses {
            for item in course.assessments where !item.isDone {
                guard let reminderDay = cal.date(byAdding: .day, value: -daysBefore, to: item.dueDate),
                      let fire = cal.date(bySettingHour: 10, minute: 0, second: 0, of: reminderDay),
                      fire > .now
                else { continue }

                let when = daysBefore == 1
                    ? String(localized: "is due tomorrow")
                    : String(localized: "is due in \(daysBefore) days")

                result.append(Reminder(
                    id: "due-\(course.courseCode)-\(item.title)-\(item.dueDate.timeIntervalSince1970)",
                    fireDate: fire,
                    title: hidesDetails ? String(localized: "An assessment \(when)") : "\(item.title) \(when)",
                    body: hidesDetails
                        ? course.courseCode
                        : item.isPassFail
                            ? "\(course.courseCode) · pass/fail"
                            : "\(course.courseCode) · \(item.weight.formatted(.number.precision(.fractionLength(0...1))))% of your grade"
                ))
            }
        }
        return result
    }

    // Builds a reminder for each class starting in the next week, set `minutesBefore` before it starts.
    static func classReminders(for sessions: [ClassSession],
                               minutesBefore: Int = AppSettings.classReminderMinutes,
                               hidesDetails: Bool = AppSettings.hideNotificationDetails) -> [Reminder] {
        let horizon = Calendar.current.date(byAdding: .day, value: classHorizonDays, to: .now) ?? .now
        var result: [Reminder] = []

        for session in sessions where session.isLive && session.start < horizon {
            let fire = session.start.addingTimeInterval(-Double(minutesBefore) * 60)
            guard fire > .now else { continue }

            let code = session.course?.courseCode ?? ""
            let time = session.start.formatted(date: .omitted, time: .shortened)
            let place = session.locationText.map { " · \($0)" } ?? ""

            result.append(Reminder(
                id: "class-\(code)-\(session.start.timeIntervalSince1970)",
                fireDate: fire,
                title: hidesDetails ? String(localized: "Class starting soon") : "\(code) \(session.type.localizedName) at \(time)",
                body: hidesDetails ? code : "Starts in \(minutesBefore) min\(place)"
            ))
        }
        return result
    }

    // Clears all pending notifications and schedules the soonest 60 reminders (iOS allows at most 64 pending local notifications).
    static func reschedule(courses: [Course], sessions: [ClassSession] = []) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let ours = pending.map(\.identifier).filter { id in prefixes.contains { id.hasPrefix($0) } }
        center.removePendingNotificationRequests(withIdentifiers: ours)

        var all: [Reminder] = []
        if AppSettings.assessmentRemindersOn { all += reminders(for: courses) }
        if AppSettings.classRemindersOn { all += classReminders(for: sessions) }

        let upcoming = all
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

