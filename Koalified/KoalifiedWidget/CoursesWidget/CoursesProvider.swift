//
//  CoursesProvider.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 28/11/2026.
//

import WidgetKit

struct CoursesProvider: TimelineProvider {

    let sampleEntry = CoursesEntry(date: .now, semesterLabel: "Semester 2, 2026", courses: [
        CourseSnapshot(courseCode: "COMP3400", title: "Functional & Logic Programming", color: .teal,
                       earnedPoints: 32, markedWeight: 40, nextTitle: "Assignment 2", nextDueDate: .now.addingTimeInterval(86400 * 3)),
        CourseSnapshot(courseCode: "DECO1800", title: "Design Computing Studio I", color: .violet,
                       earnedPoints: 18, markedWeight: 25, nextTitle: "Design Report", nextDueDate: .now.addingTimeInterval(86400 * 9)),
        CourseSnapshot(courseCode: "MATH1051", title: "Calculus & Linear Algebra I", color: .amber,
                       earnedPoints: 0, markedWeight: 0, nextTitle: "Quiz 2", nextDueDate: .now.addingTimeInterval(86400 * 5))
    ])

    func placeholder(in context: Context) -> CoursesEntry {
        sampleEntry
    }

    func getSnapshot(in context: Context, completion: @escaping (CoursesEntry) -> Void) {
        // The gallery shows sample courses; a placed widget shows the real ones straight away.
        completion(context.isPreview ? sampleEntry : makeCoursesEntry(from: loadCourses()))
    }

    /// One entry now, then another each time a course's next assessment falls due and the one after
    /// it takes its place. The app also reloads the widget whenever courses or marks change.
    func getTimeline(in context: Context, completion: @escaping (Timeline<CoursesEntry>) -> Void) {
        let courses = loadCourses()
        let now = Date.now
        let current = makeCoursesEntry(from: courses, now: now)

        let dueDates = Set(current.courses.compactMap(\.nextDueDate).filter { $0 > now })
        // A minute past the due date, so `nextAssessment` has moved on to the next one
        let moments = dueDates.sorted().map { $0.addingTimeInterval(60) }
        let entries = [current] + moments.map { makeCoursesEntry(from: courses, now: $0) }

        // Ask again after the last change, or tomorrow when nothing is coming up
        let calendar = Calendar.current
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) ?? now.addingTimeInterval(3600)
        completion(Timeline(entries: entries, policy: .after(moments.last ?? tomorrow)))
    }
}
