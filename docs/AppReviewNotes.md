# App Review notes

Paste the text below into App Store Connect → your version → **App Review Information → Notes**.
Leave **Sign-in required** unticked: there is no Koalified account. (The field holds 4,000 characters.)

---

NO ACCOUNT OR SIGN-IN IS NEEDED TO REVIEW KOALIFIED.

HOW TO REVIEW
1. Open the app. Tap "Let's Go", choose a language and tap "Continue".
2. On "Bring in your timetable", tap "Skip" (top right). A short tour explains each part of the app.
3. On the Today tab, tap "Try with sample data". The app fills with a made-up semester: courses, weekly classes, assessments and marks, past results, goals and a degree roadmap.
4. Every feature works on this data.

"Try with sample data" is on the Today tab while there are no courses. "Remove" on the "Sample data" banner (Today or Settings) clears it. The tour can be replayed from Settings (profile button, top right) → "Take the tour".

WHERE THINGS ARE
- Tabs: Today, Timetable, Courses, Calculator.
- Buttons at the top left: Degree plan, Assessment wallet, and Add.
- Button at the top right: Settings (notifications, language, Face ID lock, widgets, data removal).

ABOUT THE UQ SIGN-IN
Koalified is a planner for students of The University of Queensland (UQ). It is an independent app, not affiliated with UQ, and has no accounts or servers of its own.

Signing in to UQ is optional. It appears in two places and only saves the student from downloading a file by hand:
- Import timetable → "UQ Sign In": opens UQ's own student timetable page in a web view, so the app can pick up the student's private calendar link.
- Degree plan → import results → "Sign in to mySI-net": opens UQ's own student portal in a web view, so the app can pick up the studies report PDF the student downloads.

The sign-in pages belong to UQ and its identity provider (Okta). Koalified does not read or store the username or password. The sign-in may open Okta Verify for two-factor authentication. UQ only issues logins to its students and staff, so we cannot provide a demo login.

WITHOUT A UQ LOGIN, the same features work by:
- choosing an .ics calendar file, or pasting any calendar link;
- adding courses, classes and assessments by hand;
- choosing a studies report PDF or text file from Files.

DATA AND PERMISSIONS
- Data is stored on the device. The timetable link is kept in the Keychain.
- Notifications are optional and used for class and assessment reminders.
- Face ID is optional and only locks the app.
