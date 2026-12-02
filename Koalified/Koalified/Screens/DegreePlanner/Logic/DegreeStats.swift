//
//  DegreeStats.swift
//  Koalified
//
//  Numbers the degree plan screens show, worked out from an imported `Report` and the courses
//  in the app. Kept here so the screens only lay things out.
//

import SwiftUI
import SwiftData

/// Reads the student's `DegreePlan` for a view, with defaults until one has been saved.
/// Add `private let degree = DegreeSettings()` to a view; SwiftUI keeps it up to date like `@Query`.
struct DegreeSettings: DynamicProperty {
    @Query private var plans: [DegreePlan]
    @Query(sort: \Report.importedAt, order: .reverse) private var reports: [Report]
    @Environment(\.modelContext) private var context

    var targetGPA: Double { plans.first?.targetGPA ?? DegreePlan.defaultTargetGPA }
    /// The saved degree size, else the size of the program in the latest report (for reports saved
    /// before a size was ever set), else the default.
    var totalUnits: Int {
        plans.first?.totalUnits
            ?? reports.first.flatMap { UQProgramPreset.totalUnits(forProgram: $0.programName) }
            ?? DegreePlan.defaultTotalUnits
    }
    var plannedMarks: [String: Double] { plans.first?.plannedMarks ?? [:] }
    var plannedCourses: [PlannedCourse] { plans.first?.plannedCourses ?? [] }

    /// The plan to change, created if there isn't one yet. A new plan starts at `totalUnits`, so it
    /// keeps the imported program's size instead of dropping back to the default.
    var plan: DegreePlan {
        let isNew = plans.isEmpty
        let units = totalUnits
        let plan = context.degreePlan()
        if isNew { plan.totalUnits = units }
        return plan
    }
}

/// One point on the GPA by semester chart.
struct SemesterGPA: Identifiable {
    let id: String
    let index: Int
    let term: Term
    let year: Int
    let gpa: Double
}

/// The UQ grade (1–7) a final percentage earns.
func uqGrade(forPercent percent: Double) -> Int {
    uqGradeCutoffs.last { percent >= $0.cutoff }?.grade ?? 1
}

extension Array where Element == SemesterData {
    /// Every semester with at least one course, oldest first, including the one in progress.
    var withCourses: [SemesterData] {
        filter { !$0.courseDetail.isEmpty }
            .sorted { $0.year == $1.year ? $0.semester.sortOrder < $1.semester.sortOrder : $0.year < $1.year }
    }

    /// Semesters with results, oldest first. In-progress semesters (no units counted yet) are left out.
    var completed: [SemesterData] {
        filter { !$0.courseDetail.isEmpty && $0.unitTotal > 0 }
            .sorted { $0.year == $1.year ? $0.semester.sortOrder < $1.semester.sortOrder : $0.year < $1.year }
    }
}

extension Report {
    /// Units completed across all semesters with results.
    var unitsDone: Int { semesters.completed.reduce(0) { $0 + $1.unitTotal } }

    /// Every course with a result, across all semesters.
    var allCourses: [CourseMark] { semesters.completed.flatMap(\.courseDetail) }

    /// Each completed semester's GPA, oldest first, for the charts.
    var gpaBySemester: [SemesterGPA] {
        semesters.completed.enumerated().map { index, semester in
            SemesterGPA(id: semester.id, index: index, term: semester.semester, year: semester.year, gpa: semester.gpa)
        }
    }

    /// How much the cumulative GPA moved with the latest semester, or nil with fewer than two semesters.
    var changeSinceLastSemester: Double? {
        let done = semesters.completed
        guard done.count >= 2 else { return nil }
        return Self.cumulativeGPA(done) - Self.cumulativeGPA(done.dropLast())
    }

    /// The course with the highest grade that counts towards GPA.
    var bestCourse: CourseMark? {
        allCourses.filter { $0.grade?.gpaPoints != nil }.max { ($0.grade?.gpaPoints ?? 0) < ($1.grade?.gpaPoints ?? 0) }
    }

    /// The course with the lowest grade that counts towards GPA.
    var lowestCourse: CourseMark? {
        allCourses.filter { $0.grade?.gpaPoints != nil }.min { ($0.grade?.gpaPoints ?? 0) < ($1.grade?.gpaPoints ?? 0) }
    }

    /// Average grade needed on the units left to finish the degree on `target`.
    /// Nil when no units are left.
    func requiredAverage(for target: Double, totalUnits: Int) -> Double? {
        let remaining = totalUnits - unitsDone
        guard remaining > 0 else { return nil }
        return (target * Double(totalUnits) - cgpa * Double(unitsDone)) / Double(remaining)
    }

    /// Unit-weighted GPA of the given semesters.
    private static func cumulativeGPA<S: Sequence>(_ semesters: S) -> Double where S.Element == SemesterData {
        var points = 0.0
        var units = 0
        for semester in semesters {
            points += semester.gpa * Double(semester.unitTotal)
            units += semester.unitTotal
        }
        return units > 0 ? points / Double(units) : 0
    }
}

extension Course {
    /// Average mark so far on the marked assessments (0–100), or nil if nothing is marked.
    var averageSoFar: Double? {
        let (score, weight) = MarkCalculator.calculateTotalScore(assessments)
        return weight > 0 ? score / weight : nil
    }

    /// Percent of the final grade that has a mark (0–100).
    var percentMarked: Int {
        Int((MarkCalculator.calculateTotalScore(assessments).totalWeight * 100).rounded())
    }

    /// Average needed on the unmarked assessments to reach `grade`, or nil if it's already reached
    /// or can no longer be reached.
    func requiredPercent(for grade: Int) -> Double? {
        guard let row = MarkCalculator.gradeDetailsRows(items: assessments).first(where: { $0.grade == grade }),
              !row.achieved, row.obtainable else { return nil }
        return row.requiredPercent
    }
}

extension Array where Element == Course {
    /// Average grade of the courses that have marks, as if each finished on its average so far.
    var liveGPA: Double? {
        let grades = compactMap { $0.averageSoFar.map(uqGrade(forPercent:)) }
        guard !grades.isEmpty else { return nil }
        return Double(grades.reduce(0, +)) / Double(grades.count)
    }
}

/// Plain-language summary of the grades an average needs, e.g. "mostly 6s and 7s".
func gradeMix(for average: Double) -> String {
    switch average {
    case 6.5...: String(localized: "mostly 6s and 7s")
    case 6.0..<6.5: String(localized: "mostly 6s, with some 7s")
    case 5.5..<6.0: String(localized: "mostly 5s and 6s")
    case 4.5..<5.5: String(localized: "mostly 4s and 5s")
    default: String(localized: "mostly passes")
    }
}
