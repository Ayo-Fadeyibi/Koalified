//
//  AppSettings.swift
//  Koalified
//
//  The user's saved preferences. Views bind to these keys with `@AppStorage`; logic reads them here.
//

import Foundation

enum AppSettings {
    enum Key {
        static let assessmentReminders = "assessmentRemindersOn"
        static let assessmentReminderDays = "assessmentReminderDays"
        static let classReminders = "classRemindersOn"
        static let classReminderMinutes = "classReminderMinutes"
        static let hideNotificationDetails = "hidesNotificationDetails"
        static let blurInAppSwitcher = "blursInAppSwitcher"
        static let faceIDLock = "isFaceIDLockOn"
        static let lockDelay = "lockDelay"
    }

    private static var defaults: UserDefaults { .standard }

    private static func bool(_ key: String, default value: Bool) -> Bool {
        defaults.object(forKey: key) == nil ? value : defaults.bool(forKey: key)
    }

    private static func int(_ key: String, default value: Int) -> Int {
        defaults.object(forKey: key) == nil ? value : defaults.integer(forKey: key)
    }

    // Assessment reminders stay on by default, as they were before this was a setting.
    static var assessmentRemindersOn: Bool { bool(Key.assessmentReminders, default: true) }
    static var assessmentReminderDays: Int { max(int(Key.assessmentReminderDays, default: 1), 1) }
    static var classRemindersOn: Bool { bool(Key.classReminders, default: false) }
    /// How long before a class its reminder fires.
    static var classReminderMinutes: Int { max(int(Key.classReminderMinutes, default: 15), 1) }
    static var hideNotificationDetails: Bool { bool(Key.hideNotificationDetails, default: false) }
}
