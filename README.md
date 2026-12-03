# Koalified

A campus planner for UQ students: classes, courses and assessments, a timetable, reminders, Home Screen widgets, a target-grade calculator and a degree plan. Built with SwiftUI and SwiftData. Everything stays on the device: no accounts, no backend. With help from coursemates

> Not an official UQ app. Grades and dates come from what the student enters or imports. The ECP and Blackboard are the source of truth.

<p>
  <img src="docs/screenshots/today.png" width="240" alt="Today screen with next class card and agenda">
  <img src="docs/screenshots/courses.png" width="240" alt="Courses screen with semester list and progress">
</p>

*The Today agenda currently uses sample data until timetable import is wired in.*

## What works now
- **Timetable import:** UQ `.ics` link (signed in inside the app) or file, matched across re-imports so nothing is duplicated.
- **Today and Timetable:** next-class countdown, today's agenda, a next-7-days summary on free days, a weekly grid with a live "now" line and a day view, clash lanes, and walking directions in Apple Maps.
- **Courses and assessments:** add, edit and view courses and their assessments (weight, hurdle, pass/fail, due date), the assessment wallet, and marks.
- **Calculator:** target grades, what each mark needs, and a what-if planner.
- **Degree plan:** import a UQ studies report on-device (mySI-net or a file), GPA analytics, semester tracker, goals, roadmap and planned courses.
- **Reminders:** assessment reminders (1 to 50 days before) and class reminders (5 minutes to 2 hours before), set in Notifications. A rolling window stays under iOS's limit of 64 pending notifications.
- **Privacy:** optional Face ID or passcode lock with a delay, an app-switcher cover, and reminders that show the course code only.
- **My details:** a flip-card student profile and an optional private photo of the student card, kept on the phone only.
- **Widgets:** next class, today's schedule, courses, assessments and important dates, reading the same database through an App Group.
- **Languages:** String Catalog with 8 languages (English, Simplified and Traditional Chinese, Hindi, Indonesian, Korean, Vietnamese, Japanese). Every string in the app and widgets is translated, but all translations are machine-generated and need native review.
- **Onboarding:** language choice, year of study and timetable help.

## Not built yet
- Export and backup of your data
- Marks in widgets (so there is no "hide marks" setting yet)
- Gamification: the koala mascot, focus timer and rank system were explored and removed from this version

## Tech
SwiftUI, SwiftData, WidgetKit (shared App Group store), UserNotifications. iPhone only, designed at 393 pt wide. Designs are in Figma.

Some decisions worth reading in the code:
- `AppStore` creates one `ModelContainer` in the App Group, so the app and the widget extension read the same database.
- `NotificationScheduler` computes reminders as plain values first, then schedules the nearest 60, so the logic can be tested without the notification centre.
- `AppSync.dataChanged` is the single place that saves, reschedules reminders and reloads widget timelines.

## Roadmap
1. v0.1 Prototype: tab shell, Today, Courses, course detail, marks, SwiftData storage
2. v0.5 Beta: `.ics` import, calendar, widgets, reminders, TestFlight
3. v1.0 App Store launch
4. Next version: **Other courses**. Classes whose `.ics` entry has no term or year are kept in their own section. Once the user adds a semester and year, the course moves into Courses automatically. Designs are in Figma under "UPCOMING · 23".

## Privacy rules
- The app never asks for or handles UQ passwords.
- No scraping behind a login.
- All user data stays on the device.
- No secrets in this repo.

## Running it
Open `Koalified/Koalified.xcodeproj` in Xcode and run the **Koalified** scheme on an iPhone simulator or device. The widget and App Group need a signing team set for both targets.
