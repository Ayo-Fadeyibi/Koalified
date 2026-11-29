//
//  CoursesLogic.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 28/11/2026.
//

import Foundation
import SwiftData

/// Every course in the shared store, for the widget's timeline.
func loadCourses() -> [Course] {
    let context = ModelContext(AppStore.container)
    return (try? context.fetch(FetchDescriptor<Course>())) ?? []
}

/// The entry for `now`: the newest semester's courses, matching the app's Courses screen.
func makeCoursesEntry(from courses: [Course], now: Date = .now) -> CoursesEntry {
    let current = courses.currentSemester.sorted { $0.courseCode < $1.courseCode }
    return CoursesEntry(
        date: now,
        semesterLabel: current.first?.semesterLabel,
        courses: current.map { makeCourseSnapshot(from: $0, now: now) }
    )
}

func makeCourseSnapshot(from course: Course, now: Date = .now) -> CourseSnapshot {
    let markedWeight = course.assessments
        .filter { $0.mark != nil }
        .reduce(0) { $0 + $1.weight }
    let next = nextAssessment(from: course.assessments, now: now)

    return CourseSnapshot(
        courseCode: course.courseCode,
        title: course.title,
        color: course.color,
        earnedPoints: course.earnedPoints,
        markedWeight: markedWeight,
        nextTitle: next?.title,
        nextDueDate: next?.dueDate
    )
}
