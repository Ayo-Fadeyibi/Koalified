//
//  AssessmentItem.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 24/10/2026.
//

import Foundation
import SwiftData

/**
 This represents any piece of assessment e.g assignments, quick, problem sets or exams (Might need to add more to accomodate more type of assessments).
 This is what is stored in SwiftData for assessments
 */
@Model
final class AssessmentItem {
    var title: String // Name of the assessment
    var weight: Double // percent of the final grade, e.g. 15
    var dueDate: Date // When the assessment is due
    var mark: Double? // What the user score converted to a percentage of the final mark (markScore / markOutOf) * weight
    var markScore: Double? // This is the raw mark of the assessment that is later used to calculate the mark (e.g 17 in 17 out of 20)
    var markOutOf: Double? // What the raw score was out of (e.g. 20 in "17 out of 20").
    var course: Course? // This is the course which the assessment is based on (Users need to choose a course before they can make an assessment)
    var hurdle: Bool? // This represents if an assessment has an hurdle or not (True or false)
    var hurdlePercent: Int? // This represents the minimum percent out of a mark a user needs to get in order to pass an assessment
    var isDone: Bool = false  // Marked as done in the wallet (the ticket's stub has been ripped off).
    var isPassFail: Bool = false // Graded as pass or fail instead of a mark. These have a `weight` of 0, so they never count towards the grade, and use `passed` instead of `mark`. The result of a pass/fail assessment, or nil until it's known.
    var passed: Bool? // This represents the mark for a pass/fail assessment


    //This is standard swift initialisation of the variables, data won't be stored unless this is written
    init(title: String, weight: Double, dueDate: Date, mark: Double? = nil, course: Course? = nil, hurdle: Bool? = nil, hurdlePercent: Int? = nil, isDone: Bool = false, isPassFail: Bool = false) {
        self.title = title
        self.weight = weight
        self.dueDate = dueDate
        self.mark = mark
        self.course = course
        self.hurdle = hurdle
        self.hurdlePercent = hurdlePercent
        self.isDone = isDone
        self.isPassFail = isPassFail
    }

    // A mark, or a pass/fail result, has been recorded.
    var hasResult: Bool { isPassFail ? passed != nil : mark != nil }

    // "25%", or "Pass/fail" for work that isn't weighted.
    var weightLabel: String {
        isPassFail
            ? String(localized: "Pass/fail")
            : "\(weight.formatted(.number.precision(.fractionLength(0...2))))%"
    }

    // "85%", "Pass" or "Fail", or nil while there's no result.
    var resultLabel: String? {
        if isPassFail {
            return passed.map { $0 ? String(localized: "Pass") : String(localized: "Fail") }
        }
        return mark.map { ($0 / 100).formatted(.percent.precision(.fractionLength(0))) } //.percent formatter expects a fractional proportion (0.85 for 85%), so dividing by 100 converts a 0–100 score into the expected decimal format. Multiplies the decimal (0.85) back by 100 and appends the localized percent symbol (%).
    }
}
