//
//  DemoData.swift
//  Koalified
//
//  "Try with sample data": a made-up semester and degree history, so the whole app can be used
//  without a UQ login. Everything it inserts is remembered, so removing it leaves the user's own data alone.
//

import Foundation
import SwiftData

@MainActor
enum DemoData {
    /// True in UserDefaults while sample data is in the database.
    static let isLoadedKey = "isUsingSampleData"
    private static let idsKey = "sampleDataIDs"
    private static let userName = "Sample Student"
    private static let program = "Bachelor of Engineering (Honours)"

    static var isLoaded: Bool { UserDefaults.standard.bool(forKey: isLoadedKey) }

    // MARK: - Loading

    /// Adds the sample data, dated around `now` so Today always has something to show.
    /// Does nothing if there are already courses, so it never mixes into real ones.
    static func load(into context: ModelContext, now: Date = .now) {
        guard (try? context.fetchCount(FetchDescriptor<Course>())) == 0 else { return }

        let calendar = Calendar.current
        let month = calendar.component(.month, from: now)
        let term: Term = month <= 6 ? .S1 : .S2
        let year = calendar.component(.year, from: now)

        var inserted: [any PersistentModel] = []
        func insert<T: PersistentModel>(_ model: T) -> T {
            context.insert(model)
            inserted.append(model)
            return model
        }

        // Courses
        func course(_ code: String, _ title: String, _ color: CourseColor) -> Course {
            insert(Course(courseCode: code, title: title, term: term, year: year, color: color))
        }
        let algorithms = course("COMP3506", "Algorithms and Data Structures", .teal)
        let software = course("CSSE3200", "Software Engineering Studio", .violet)
        let databases = course("INFS2200", "Relational Database Systems", .blue)
        let maths = course("MATH2302", "Discrete Mathematics II", .amber)

        addClasses(to: context, courses: [algorithms, software, databases, maths], now: now, calendar: calendar)

        // Assessments, due relative to today. Past ones have marks.
        func assess(_ course: Course, _ title: String, _ weight: Double, inDays days: Int,
                    score: Double? = nil, outOf: Double = 100) {
            let day = calendar.date(byAdding: .day, value: days, to: now) ?? now
            let due = calendar.date(bySettingHour: 23, minute: 59, second: 0, of: day) ?? day
            let item = AssessmentItem(title: title, weight: weight, dueDate: due)
            context.insert(item)
            item.course = course
            if let score {
                item.markScore = score
                item.markOutOf = outOf
                item.mark = score / outOf * 100
                item.isDone = true
            }
        }
        assess(algorithms, "Problem set 1", 15, inDays: -21, score: 41, outOf: 50)
        assess(algorithms, "Mid-semester exam", 20, inDays: -9, score: 31, outOf: 40)
        assess(algorithms, "Assignment 2", 25, inDays: 5)
        assess(algorithms, "Final exam", 40, inDays: 40)
        assess(software, "Sprint 1 review", 20, inDays: -14, score: 17, outOf: 20)
        assess(software, "Sprint 2 review", 30, inDays: 2)
        assess(software, "Studio portfolio", 50, inDays: 33)
        assess(databases, "Quiz 1", 10, inDays: -17, score: 9, outOf: 10)
        assess(databases, "SQL assignment", 30, inDays: 9)
        assess(databases, "Final exam", 60, inDays: 43)
        assess(maths, "Assignment 1", 20, inDays: -6, score: 14, outOf: 20)
        assess(maths, "Assignment 2", 20, inDays: 15)
        assess(maths, "Final exam", 60, inDays: 47)

        let courseGoal = CourseGoal(targetGrade: 6)
        context.insert(courseGoal)   // deleted with its course
        courseGoal.course = algorithms

        // Degree history, goals and roadmap
        _ = insert(report(before: term, year: year))

        if (try? context.fetchCount(FetchDescriptor<DegreeGoal>())) == 0 {
            _ = insert(DegreeGoal(targetGPA: 6))
        }
        let goalKey = "\(year)-\(term)"
        if (try? context.fetch(FetchDescriptor<SemesterGoal>()))?.contains(where: { $0.key == goalKey }) != true {
            _ = insert(SemesterGoal(term: term, year: year, targetGPA: 6))
        }

        let plan: DegreePlan
        if let existing = try? context.fetch(FetchDescriptor<DegreePlan>()).first {
            plan = existing
        } else {
            plan = insert(DegreePlan(targetGPA: 6, totalUnits: 64))
        }
        let next: (term: Term, year: Int) = term == .S1 ? (.S2, year) : (.S1, year + 1)
        for code in ["COMP4500", "DECO3801"] {
            let planned = insert(PlannedCourse(courseCode: code, term: next.term, year: next.year))
            planned.plan = plan
        }

        if (try? context.fetchCount(FetchDescriptor<UserDetails>())) == 0 {
            _ = insert(UserDetails(userName: userName, userUniversity: "The University of Queensland",
                                   program: program))
        }

        // Saving gives the models their permanent identifiers, which are what we remember.
        try? context.save()
        let ids = inserted.map(\.persistentModelID)
        UserDefaults.standard.set(try? JSONEncoder().encode(ids), forKey: idsKey)
        UserDefaults.standard.set(true, forKey: isLoadedKey)
        AppSync.dataChanged(in: context)
    }

    /// Weekly classes from five weeks ago to eight weeks ahead, plus one later today if there isn't one.
    private static func addClasses(to context: ModelContext, courses: [Course], now: Date, calendar: Calendar) {
        // (days after Monday, hour, length in hours, type, room, building, course index)
        let weekly: [(Int, Int, Int, SessionType, String, String, Int)] = [
            (0, 10, 2, .LEC, "50-T203", "Hawken Engineering Building", 0),
            (0, 14, 2, .STU, "78-224", "General Purpose South", 1),
            (1, 9, 2, .LEC, "07-222", "Parnell Building", 2),
            (1, 13, 1, .TUT, "50-N201", "Hawken Engineering Building", 0),
            (2, 11, 2, .LEC, "81-313", "Otto Hirschfeld Building", 3),
            (2, 15, 2, .PRA, "78-336", "General Purpose South", 2),
            (3, 10, 2, .STU, "78-224", "General Purpose South", 1),
            (4, 12, 1, .TUT, "67-141", "Priestley Building", 3),
        ]

        let today = calendar.startOfDay(for: now)
        let daysSinceMonday = (calendar.component(.weekday, from: today) + 5) % 7
        guard let monday = calendar.date(byAdding: .day, value: -daysSinceMonday, to: today) else { return }

        var hasClassLaterToday = false
        func add(_ start: Date, _ end: Date, _ type: SessionType, _ room: String, _ building: String, _ course: Course) {
            let session = ClassSession(start: start, end: end, type: type, room: room, building: building)
            context.insert(session)   // deleted with its course
            session.course = course
        }

        for week in -5...8 {
            for (offset, hour, length, type, room, building, index) in weekly {
                guard let day = calendar.date(byAdding: .day, value: week * 7 + offset, to: monday),
                      let start = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day) else { continue }
                let end = start.addingTimeInterval(Double(length) * 3600)
                if calendar.isDate(start, inSameDayAs: now), end > now { hasClassLaterToday = true }
                add(start, end, type, room, building, courses[index])
            }
        }

        // So the next-class card is on Today whenever the app is tried, weekends and evenings included.
        guard !hasClassLaterToday else { return }
        let hour = calendar.component(.hour, from: now)
        let start: Date
        if hour < 8 {
            start = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: now) ?? now
        } else if hour < 20 {
            start = calendar.date(bySettingHour: hour + 1, minute: 0, second: 0, of: now) ?? now
        } else {
            start = now.addingTimeInterval(-10 * 60)   // late at night: show one in progress
        }
        let lastMinute = calendar.date(bySettingHour: 23, minute: 59, second: 0, of: now) ?? now
        add(start, min(start.addingTimeInterval(3600), lastMinute), .PAS, "50-S201",
            "Hawken Engineering Building", courses[0])
    }

    /// Four completed semesters before the sample one.
    private static func report(before term: Term, year: Int) -> Report {
        // Walk back two years' worth of Semester 1 and 2, oldest first.
        var past: [(term: Term, year: Int)] = []
        var current = (term: term, year: year)
        for _ in 0..<4 {
            current = current.term == .S1 ? (.S2, current.year - 1) : (.S1, current.year)
            past.insert(current, at: 0)
        }

        let results: [(gpa: Double, courses: [(String, String, UQGrade)])] = [
            (5.0, [("CSSE1001", "Introduction to Software Engineering", .five),
                   ("MATH1051", "Calculus & Linear Algebra I", .four),
                   ("ENGG1100", "Professional Engineering", .six)]),
            (5.33, [("CSSE2002", "Programming in the Large", .five),
                    ("MATH1052", "Multivariate Calculus", .five),
                    ("DECO1400", "Introduction to Web Design", .six)]),
            (6.0, [("CSSE2310", "Computer Systems Principles", .six),
                   ("STAT2201", "Analysis of Engineering Data", .seven),
                   ("MATH1061", "Discrete Mathematics", .five)]),
            (6.33, [("CSSE2010", "Introduction to Computer Systems", .six),
                    ("INFS1200", "Introduction to Information Systems", .seven),
                    ("DECO2500", "Human-Computer Interaction", .six)]),
        ]

        let semesters = zip(past, results).map { when, result in
            SemesterData(programName: program, plan: "Software Engineering",
                         semester: when.term, year: when.year,
                         courseDetail: result.courses.map { code, title, grade in
                             CourseMark(courseCode: code, courseTitle: title, unit: 2,
                                        grade: grade, rawGrade: grade.rawValue)
                         },
                         gpa: result.gpa, unitTotal: result.courses.count * 2)
        }
        return Report(programName: program, cgpa: 5.67, semesters: semesters)
    }

    // MARK: - Removing

    /// Deletes what `load` added. Courses and results the user added or imported themselves stay.
    static func remove(from context: ModelContext) {
        guard isLoaded else { return }
        // Kept as an array on purpose: a decoded identifier equals the stored one but hashes differently,
        // so looking it up in a Set silently finds nothing.
        let ids: [PersistentIdentifier] = UserDefaults.standard.data(forKey: idsKey)
            .flatMap { try? JSONDecoder().decode([PersistentIdentifier].self, from: $0) } ?? []

        func sample<T: PersistentModel>(_ type: T.Type) -> [T] {
            ((try? context.fetch(FetchDescriptor<T>())) ?? []).filter { ids.contains($0.persistentModelID) }
        }

        sample(Course.self).forEach { context.delete($0) }   // takes classes, assessments and course goals
        sample(Report.self).forEach { context.delete($0) }
        sample(DegreeGoal.self).forEach { context.delete($0) }
        sample(SemesterGoal.self).forEach { context.delete($0) }
        let planned = sample(PlannedCourse.self)
        planned.forEach { context.delete($0) }
        // A plan the sample created is only dropped if the user hasn't put courses of their own on it.
        for plan in sample(DegreePlan.self) where plan.plannedCourses.allSatisfy({ ids.contains($0.persistentModelID) }) {
            context.delete(plan)
        }
        // Keep the details if the user has since typed their own name in.
        sample(UserDetails.self).filter { $0.userName == userName }.forEach { context.delete($0) }

        UserDefaults.standard.removeObject(forKey: idsKey)
        UserDefaults.standard.set(false, forKey: isLoadedKey)
        AppSync.dataChanged(in: context)
    }
}
