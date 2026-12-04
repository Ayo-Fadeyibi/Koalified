//
//  DegreePlan.swift
//  Koalified

import Foundation
import SwiftData

/**
 The student's degree plan: their goal, the size of their degree, marks tried in the what-if planner, and courses planned for future semesters. There is only ever one; the imported results live in `Report`.
 */
@Model
final class DegreePlan {
    static let defaultTargetGPA = 6.0
    static let defaultTotalUnits = 48
    static let unitChoices = [32, 48, 64, 72, 96]
    static let targetChoices = [5.0, 5.5, 6.0, 6.5, 7.0]

    /// The GPA the student is aiming for on a 7-point scale (e.g., `6.0`).
    var targetGPA: Double = DegreePlan.defaultTargetGPA

    /// Total units required to complete the degree (e.g., `48` for a standard bachelor's, `64` for engineering honours).
    var totalUnits: Int = DegreePlan.defaultTotalUnits

    /// No longer written or read; kept so existing data doesn't need migrating.
    var plannedMarks: [String: Double] = [:]

    /// Courses included in this plan. Deleting the plan cascades and removes all associated courses.
    @Relationship(deleteRule: .cascade)
    var plannedCourses: [PlannedCourse] = []

    init(
        targetGPA: Double = DegreePlan.defaultTargetGPA,
        totalUnits: Int = DegreePlan.defaultTotalUnits
    ) {
        self.targetGPA = targetGPA
        self.totalUnits = totalUnits
    }
}

// A course the student plans to take in a future semester, shown on the degree roadmap.
@Model
final class PlannedCourse {
    var courseCode: String
    var term: Term
    var year: Int
    var units: Int
    var plan: DegreePlan?
    var planMark: Double?

    init(courseCode: String, term: Term, year: Int, units: Int = 2, planMark: Double? = nil) {
        self.courseCode = courseCode
        self.term = term
        self.year = year
        self.units = units
        self.planMark = planMark
    }
}

extension ModelContext {
    /// The degree plan, created the first time it's needed.
    func degreePlan() -> DegreePlan {
        if let plan = try? fetch(FetchDescriptor<DegreePlan>()).first {
            return plan
        }
        let plan = DegreePlan()
        insert(plan)
        return plan
    }
}
