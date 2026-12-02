//
//  Goal.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 2/12/2026.
//

import SwiftData
import Foundation

@Model
final class CourseGoal {
    var targetGrade: Double
    var createdAt: Date = Date.now
    var course: Course?

    init(targetGrade: Double) {
        self.targetGrade = targetGrade
    }
}

@Model
final class SemesterGoal {
    @Attribute(.unique) var key: String
    var targetGPA: Double
    var term: Term
    var year: Int

    init(term: Term, year: Int, targetGPA: Double) {
        self.key = "\(year)-\(term)"
        self.term = term
        self.year = year
        self.targetGPA = targetGPA
    }
}
@Model
final class DegreeGoal {
    @Attribute(.unique) var id: String = "degree"
    var targetGPA: Double
    var createdAt: Date = Date.now

    init(targetGPA: Double) { self.targetGPA = targetGPA }
}
