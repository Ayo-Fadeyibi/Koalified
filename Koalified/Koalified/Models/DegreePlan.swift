//
//  DegreePlan.swift
//  Koalified
//
//  The student's degree plan: their goal, the size of their degree, marks tried in the what-if planner,
//  and courses planned for future semesters. There is only ever one; the imported results live in `Report`.
//

import Foundation
import SwiftData

@Model
final class DegreePlan {
    /// The GPA the student is aiming for, e.g. 6.0.
    var targetGPA: Double = DegreePlan.defaultTargetGPA
    /// Units needed to finish the degree, e.g. 48 for most bachelor's degrees, 64 for engineering honours.
    var totalUnits: Int = DegreePlan.defaultTotalUnits
    /// Final marks saved from the what-if planner, keyed by course code, e.g. ["CSSE1001": 78].
    var plannedMarks: [String: Double] = [:]

    @Relationship(deleteRule: .cascade)
    var plannedCourses: [PlannedCourse] = []

    init() {}

    static let defaultTargetGPA = 6.0
    static let defaultTotalUnits = 48
    /// Choices offered by the units menu.
    static let unitChoices = [32, 48, 64, 72, 96]
    /// Choices offered on Set your goal.
    static let targetChoices = [5.0, 5.5, 6.0, 6.5, 7.0]
}

/// A course the student plans to take in a future semester, shown on the degree roadmap.
@Model
final class PlannedCourse {
    var courseCode: String
    var term: Term
    var year: Int
    var units: Int
    var plan: DegreePlan?

    init(courseCode: String, term: Term, year: Int, units: Int = 2) {
        self.courseCode = courseCode
        self.term = term
        self.year = year
        self.units = units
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
