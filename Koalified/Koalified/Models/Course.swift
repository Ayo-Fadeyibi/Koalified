import Foundation
import SwiftData

// The teaching period a course runs in.
enum Term: String, Codable, CaseIterable {
    case S1, S2, S3

    // Display name, e.g. "Semester 1".
    var label: String {
        switch self {
        case .S1: return "Semester 1"
        case .S2: return "Semester 2"
        case .S3: return "Summer"
        }
    }
    
    // This defines the hierachy of each term, making it easier to filter and sort
    var sortOrder: Int {
        switch self {
        case .S3: return 1
        case .S1: return 2
        case .S2: return 3
        }
    }
}

/**
 A university course the student is taking. Owns its class sessions and assessments. Deleting a course deletes both.
 */
@Model
final class Course {
    var courseCode: String // This represents the code of a course extracted from the timetable e.g CSSE2010
    var title: String? // This represents the title of the course e.g Function and Logical Programming
    var term: Term // The term the course is held
    var year: Int // The year the course was attended
    var semesterLabel: String { "\(term.label), \(year)" } // Combined term and year, e.g. "Semester 2, 2026".
    var color: CourseColor // This represents the color of a course which helps differentiate each course apart

    // Deleting a course will delete any session related to it
    @Relationship(deleteRule: .cascade)
    var sessions: [ClassSession] = []

    // Deleting a course will delete any assessments related to it
    @Relationship(deleteRule: .cascade)
    var assessments: [AssessmentItem] = []
    
    // Deleting a course will delete any goal related to it
    @Relationship(deleteRule: .cascade, inverse: \CourseGoal.course)
    var goal: CourseGoal?

    //This is standard swift initialisation of the variables, data won't be stored unless this is written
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
    }

    // Points earned so far: weight × mark ÷ 100 for every assessment that has a mark.
    var earnedPoints: Double {
        assessments.reduce(0) { total, item in
            guard let mark = item.mark else { return total }
            return total + item.weight * mark / 100
        }
    }

    // Returns the remaining percentage of the final grade (0–100) not yet allocated to an assessment.
    //
    // - Parameter item: An assessment to exclude from the calculation. Pass the item currently
    //   being edited so its existing weight counts toward the available pool.
    // - Returns: The unallocated percentage, rounded to two decimal places and clamped to a minimum of `0`.
    func unassignedWeight(excluding item: AssessmentItem? = nil) -> Double {
        let assigned = assessments
            .filter { $0 !== item }
            .reduce(0) { $0 + $1.weight }

        // Round to two decimal places to prevent binary floating-point drift (e.g. 100 - 99.99).
        return max(((100 - assigned) * 100).rounded() / 100, 0)
    }

}

/**
 This extension adds a defensive isLive computed property to every SwiftData @Model class in your app, giving SwiftUI views a safe way to check whether a database object still exists before reading its properties.
 */
extension PersistentModel {
    /**
     False once the model has been deleted and the delete saved. SwiftUI can redraw a row for a model before the `@Query` that listed it refreshes, and reading a deleted model's attributes then crashes ("backing data was detached from a context"), so rows check this first.
     */
    var isLive: Bool { modelContext != nil && !isDeleted }
}
