//
//  CourseSnapshot.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 28/11/2026.
//

import Foundation

/// What the courses widget shows for one course, copied out of the store so the view never reads a model.
struct CourseSnapshot: Equatable {
    let courseCode: String
    let title: String?
    let color: CourseColor
    /// Points banked so far out of 100, from the marked assessments.
    let earnedPoints: Double
    /// Percent of the final grade that has been marked.
    let markedWeight: Double
    /// The soonest assessment with no mark or result that isn't due yet.
    let nextTitle: String?
    let nextDueDate: Date?

    /// Average mark on what's been marked so far, or nil before anything has a mark.
    var average: Double? {
        markedWeight > 0 ? earnedPoints / markedWeight * 100 : nil
    }
}
