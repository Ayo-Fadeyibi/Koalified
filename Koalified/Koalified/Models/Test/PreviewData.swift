import SwiftData
import Foundation

/// Builds a date in 2026 from a day and month, for sample assessment due dates.
private func day(_ d: Int, _ m: Int) -> Date {
    Calendar.current.date(from: DateComponents(year: 2026, month: m, day: d))!
}

/// In-memory SwiftData container pre-filled with sample courses and assessments, for previews.
@MainActor
enum PreviewData {
    static let container: ModelContainer = makeContainer(withClashes: false)

    /// The same sample data plus overlapping classes: two clashing on Monday and three on Wednesday.
    static let clashContainer: ModelContainer = makeContainer(withClashes: true)

    private static func makeContainer(withClashes: Bool) -> ModelContainer {
        let container = try! ModelContainer(
            for: Course.self, ClassSession.self, AssessmentItem.self, Report.self, DegreePlan.self, PlannedCourse.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = container.mainContext

        let csse = Course(courseCode: "CSSE1001",
                          title: "Introduction to Software Engineering",
                          term: .S2, year: 2026, color: .teal)
        let math = Course(courseCode: "MATH1051",
                          title: "Calculus & Linear Algebra I",
                          term: .S2, year: 2026, color: .blue)
        context.insert(csse)
        context.insert(math)

        let items = [
            AssessmentItem(title: "Weekly labs", weight: 10, dueDate: day(16, 10), mark: 80, course: csse),
            AssessmentItem(title: "Assignment 1", weight: 20, dueDate: day(9, 10), mark: 60, course: csse),
            AssessmentItem(title: "Software project", weight: 30, dueDate: day(23, 10), course: csse),
            AssessmentItem(title: "Final exam", weight: 40, dueDate: day(6, 11), course: csse),
        ]
        items.forEach { context.insert($0) }

        // Sample classes in the current week, so the timetable grid has something to show.
        let calendar = Calendar.current
        let monday = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: .now))!
        func session(_ dayOffset: Int, _ hour: Int, _ hours: Int, _ type: SessionType,
                     _ room: String, _ building: String, _ course: Course) -> ClassSession {
            let date = calendar.date(byAdding: .day, value: dayOffset, to: monday)!
            let start = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: date)!
            return ClassSession(start: start, end: start.addingTimeInterval(Double(hours) * 3600),
                                type: type, room: room, building: building, course: course)
        }
        let sessions = [
            session(0, 10, 2, .LEC, "E302", "Forgan Smith Building", csse),
            session(1, 14, 2, .PRA, "Room 222", "General Purpose South", csse),
            session(2, 9, 1, .LEC, "Room 101", "Hawken Engineering", math),
            session(3, 13, 1, .TUT, "Room 204", "Priestley Building", math),
        ]
        sessions.forEach { context.insert($0) }

        if withClashes {
            let deco = Course(courseCode: "DECO1400", title: "Introduction to Web Design",
                              term: .S2, year: 2026, color: .violet)
            let stat = Course(courseCode: "STAT1201", title: "Analysis of Scientific Data",
                              term: .S2, year: 2026, color: .amber)
            context.insert(deco)
            context.insert(stat)
            let clashing = [
                session(0, 10, 2, .TUT, "Room 115", "Hawken Engineering", deco),
                session(2, 9, 2, .LEC, "E215", "Priestley Building", deco),
                session(2, 9, 1, .PRA, "Lab 3", "Michie Building", stat),
            ]
            clashing.forEach { context.insert($0) }
        }

        context.insert(sampleReport)

        let plan = DegreePlan()
        context.insert(plan)
        for code in ["COMP3506", "CSSE3200"] {
            let course = PlannedCourse(courseCode: code, term: .S1, year: 2027)
            context.insert(course)
            course.plan = plan
        }

        // Give preview models permanent identifiers before SwiftUI uses them in collections.
        try! context.save()
        return container
    }

    /// A studies report with four completed semesters, for the degree plan previews.
    private static var sampleReport: Report {
        func mark(_ code: String, _ title: String, _ grade: UQGrade) -> CourseMark {
            CourseMark(courseCode: code, courseTitle: title, unit: 2, grade: grade, rawGrade: grade.rawValue)
        }
        func semester(_ term: Term, _ year: Int, _ gpa: Double, _ courses: [CourseMark]) -> SemesterData {
            SemesterData(programName: "Bachelor of Engineering (Honours)", plan: "Software Engineering",
                         semester: term, year: year, courseDetail: courses, gpa: gpa, unitTotal: courses.count * 2)
        }
        return Report(programName: "Bachelor of Engineering (Honours)", cgpa: 5.68, semesters: [
            semester(.S1, 2024, 5.0, [mark("CSSE1001", "Intro to Software Engineering", .five),
                                      mark("MATH1051", "Calculus & Linear Algebra I", .four),
                                      mark("ENGG1100", "Professional Engineering", .six)]),
            semester(.S2, 2024, 5.33, [mark("CSSE2002", "Programming in the Large", .five),
                                       mark("MATH1052", "Multivariate Calculus", .five),
                                       mark("DECO1400", "Intro to Web Design", .six)]),
            semester(.S1, 2025, 6.0, [mark("CSSE2310", "Computer Systems Principles", .six),
                                      mark("STAT2201", "Analysis of Engineering Data", .seven),
                                      mark("MATH1061", "Discrete Mathematics", .five)]),
            semester(.S2, 2025, 6.33, [mark("CSSE2010", "Intro to Computer Systems", .six),
                                       mark("COMP3506", "Algorithms and Data Structures", .six),
                                       mark("INFS1200", "Intro to Information Systems", .seven)]),
        ])
    }
}
