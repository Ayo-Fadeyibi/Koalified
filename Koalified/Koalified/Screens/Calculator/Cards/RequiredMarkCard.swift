//
//  RequiredMarkCard.swift
//  Koalified
//

import SwiftUI
import SwiftData

/// "To reach a 6" card: the points needed from each assessment still to be marked, and pass/fail work
/// that still has to be passed. The average needed, and whether the grade is locked in or out of reach,
/// are on `GradeTargetsCard`, so this card hides itself when the target is already settled.
struct RequiredMarkCard: View {
    let course: Course
    let targetGrade: Int

    /// Graded assessments with no mark yet, soonest first.
    private var remaining: [AssessmentItem] {
        course.assessments.filter { !$0.isPassFail && $0.mark == nil }.sorted { $0.dueDate < $1.dueDate }
    }

    /// Pass/fail assessments with no result yet. They don't change the points needed, but still have to be passed.
    private var passFailLeft: [AssessmentItem] {
        course.assessments.filter { $0.isPassFail && $0.passed == nil }.sorted { $0.dueDate < $1.dueDate }
    }

    var body: some View {
        let target = MarkCalculator.gradeDetailsRows(items: course.assessments).first { $0.grade == targetGrade }

        if let target, target.obtainable, !target.achieved {
            card(needed: target.requiredPercent)
        }
    }

    private func card(needed: Double) -> some View {
        let remainingWeight = Double(MarkCalculator.remainingWeight(course.assessments))
        // Weight no assessment has claimed yet (the course adds up to less than 100%).
        let unassigned = remainingWeight - remaining.reduce(0) { $0 + $1.weight }

        return PlainCard {
            HStack(alignment: .firstTextBaseline) {
                CardHeading("TO REACH A \(targetGrade)")
            }

            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 10) {
                ForEach(remaining) { item in
                    GridRow {
                        titleAndDate(item.title, date: item.dueDate)
                        weight(item.weightLabel)
                        pointsLabel(needed * item.weight / 100, of: item.weight)
                    }
                }

                if unassigned > 0.5 {
                    GridRow {
                        titleAndDate(String(localized: "Not yet assigned"), date: nil)
                        weight("\(Int(unassigned.rounded()))%")
                        pointsLabel(needed * unassigned / 100, of: unassigned)
                    }
                }

                ForEach(passFailLeft) { item in
                    GridRow {
                        titleAndDate(item.title, date: item.dueDate)
                        weight(String(localized: "P/F"))
                        Text("Pass")
                            .gridColumnAlignment(.trailing)
                    }
                }
            }
            .font(.fredoka(.body, .semibold))
            .foregroundStyle(Color.textPrimary)
        }
    }

    // MARK: - Cells

    private func titleAndDate(_ title: String, date: Date?) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(.fredoka(.body, .medium))
                .lineLimit(1)
            if let date {
                Text(date, format: .dateTime.day().month(.abbreviated))
                    .font(.fredoka(.caption))
                    .foregroundStyle(Color.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func weight(_ label: String) -> some View {
        Text(verbatim: label)
            .font(.fredoka(.subheadline))
            .foregroundStyle(Color.textSecondary)
            .gridColumnAlignment(.trailing)
    }

    /// "31.4 / 40", the points to score out of the points available; `unit` adds "pts".
    private func pointsLabel(_ points: Double, of available: Double, unit: Bool = false) -> some View {
        let format: (Double) -> String = { $0.formatted(.number.precision(.fractionLength(0...1))) }
        return Text(unit ? "\(format(points)) / \(format(available)) pts" : "\(format(points)) / \(format(available))")
            .monospacedDigit()
            .gridColumnAlignment(.trailing)
    }
}

// Shows the card for the first sample course (CSSE1001, which has marked and unmarked work).
private struct RequiredMarkCardPreview: View {
    @Query(sort: \Course.courseCode) private var courses: [Course]

    var body: some View {
        if let course = courses.first {
            RequiredMarkCard(course: course, targetGrade: 6)
                .padding()
        }
    }
}

#Preview {
    RequiredMarkCardPreview()
        .modelContainer(PreviewData.container)
}
