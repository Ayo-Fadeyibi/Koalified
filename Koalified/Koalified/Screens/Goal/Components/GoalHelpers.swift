//
//  GoalHelpers.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 2/12/2026.
//

import Foundation

extension Array where Element == SemesterGoal {
    /// The goal for the semester `courses` belong to (the current semester's courses, usually).
    func goal(for courses: [Course]) -> SemesterGoal? {
        guard let first = courses.first else { return nil }
        return self.first { $0.term == first.term && $0.year == first.year }
    }
}

extension Course {
    /// True when the course has a goal and its average so far already earns that grade.
    var isOnTrackForGoal: Bool {
        guard let target = goal.map({ Int($0.targetGrade) }), let average = averageSoFar else { return false }
        return uqGrade(forPercent: average) >= target
    }
}

/// e.g. "Average so far 5.8 · 0.2 to go".
func goalProgressLine(current: Double?, target: Double?, prefix: String) -> String {
    let format: (Double) -> String = { $0.formatted(.number.precision(.fractionLength(1))) }
    guard let current else { return String(localized: "Add marks to see how you're going") }
    guard let target else { return "\(prefix) \(format(current))" }
    let gap = target - current
    return gap > 0
        ? String(localized: "\(prefix) \(format(current)) · \(format(gap)) to go")
        : String(localized: "\(prefix) \(format(current)) · on target")
}
