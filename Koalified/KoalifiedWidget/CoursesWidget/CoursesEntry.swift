//
//  CoursesEntry.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 28/11/2026.
//

import WidgetKit

struct CoursesEntry: TimelineEntry {
    let date: Date
    /// "Semester 2, 2026", or nil when there are no courses.
    let semesterLabel: String?
    /// The current semester's courses, in course-code order.
    let courses: [CourseSnapshot]
}
