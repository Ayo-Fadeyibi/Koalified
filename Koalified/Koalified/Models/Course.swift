import Foundation
import SwiftData

/// The teaching period a course runs in.
enum Term: String, Codable, CaseIterable {
    case S1, S2, S3

    /// Display name, e.g. "Semester 1".
    var label: String {
        switch self {
        case .S1: return "Semester 1"
        case .S2: return "Semester 2"
        case .S3: return "Summer"
        }
    }
    
    var sortOrder: Int {
        switch self {
        case .S3: return 1
        case .S1: return 2
        case .S2: return 3
        }
    }
}

/// A university course the student is taking. Owns its class sessions and assessments;
/// deleting a course deletes both.
@Model
final class Course {
    var courseCode: String
    var title: String?
    var term: Term
    var year: Int
    /// Combined term and year, e.g. "Semester 2, 2026".
    var semesterLabel: String { "\(term.label), \(year)" }
    var color: CourseColor
    var censusDate: Date?
    var lastDropDate: Date?

    @Relationship(deleteRule: .cascade)
    var sessions: [ClassSession] = []

    @Relationship(deleteRule: .cascade)
    var assessments: [AssessmentItem] = []

    init(courseCode: String,
         title: String? = nil,
         term: Term,
         year: Int,
         color: CourseColor,
         censusDate: Date? = nil,
         lastDropDate: Date? = nil) {
        self.courseCode = courseCode
        self.title = title
        self.term = term
        self.year = year
        self.color = color
        self.censusDate = censusDate
        self.lastDropDate = lastDropDate
    }

    /// Points earned so far: weight × mark ÷ 100 for every assessment that has a mark.
    var earnedPoints: Double {
        assessments.reduce(0) { total, item in
            guard let mark = item.mark else { return total }
            return total + item.weight * mark / 100
        }
    }

    /// Percent of the final grade not yet given to an assessment, never below 0.
    /// Pass the assessment being edited as `excluding` so its current weight counts as free.
    func unassignedWeight(excluding item: AssessmentItem? = nil) -> Double {
        let assigned = assessments
            .filter { $0 !== item }
            .reduce(0) { $0 + $1.weight }
        // Rounded to hundredths so weights like 33.33 + 33.33 + 33.34 add up to exactly 100.
        return max(((100 - assigned) * 100).rounded() / 100, 0)
    }
}

extension PersistentModel {
    /// False once the model has been deleted and the delete saved. SwiftUI can redraw a row for a model
    /// before the `@Query` that listed it refreshes, and reading a deleted model's attributes then
    /// crashes ("backing data was detached from a context"), so rows check this first.
    var isLive: Bool { modelContext != nil && !isDeleted }
}
