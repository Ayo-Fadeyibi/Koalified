//
//  GradeTargetsCard.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 2/12/2026.
//

import SwiftUI
import SwiftData

/// "Grade targets" card: for each passing grade (4–7), the exact average needed on what's still to be
/// marked, or a flag when that grade is already locked in or can no longer be reached. Tapping a row
/// picks it as the target.
struct GradeTargetsCard: View {
    let course: Course
    @Binding var targetGrade: Int
    /// Counts taps on the rows, so the haptic only plays for this card and not when the picker changes the grade.
    @State private var taps = 0

    /// UQ's names for the passing grades.
    static let gradeNames: [Int: LocalizedStringKey] = [
        4: "Pass", 5: "Credit", 6: "Distinction", 7: "High Distinction",
    ]

    var body: some View {
        let rows = MarkCalculator.gradeDetailsRows(items: course.assessments).filter { $0.grade >= 4 }
        let remainingWeight = MarkCalculator.remainingWeight(course.assessments)

        PlainCard {
            CardHeading("GRADE TARGETS")
            Text(remainingWeight > 0
                 ? "What you need on the \(percentText(Double(remainingWeight))) still to be marked."
                 : "Everything has been marked.")
                .secondaryTextStyling()

            ForEach(rows.reversed()) { row in
                if row.grade != rows.last?.grade { CardDivider() }
                Button {
                    targetGrade = row.grade
                    taps += 1
                } label: {
                    rowContent(row)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(row.grade == targetGrade ? .isSelected : [])
            }
        }
        .sensoryFeedback(.selection, trigger: taps)
    }

    private func rowContent(_ row: GradeDetailsRow) -> some View {
        let isSelected = row.grade == targetGrade

        return HStack(spacing: 12) {
            Text("\(row.grade)")
                .font(.fredoka(.headline, .bold))
                .foregroundStyle(Color.textPrimary)
                .frame(width: 36, height: 36)
                .background(Color.gradeTint(row.grade), in: Circle())
                .overlay(Circle().strokeBorder(Color.inkBorder, lineWidth: isSelected ? 3 : 2))

            Text(Self.gradeNames[row.grade] ?? "")
                .font(.fredoka(.body, isSelected ? .bold : .medium))
                .foregroundStyle(Color.textPrimary)

            Spacer(minLength: 8)

            status(row)
        }
        .padding(.vertical, 2)
        .contentShape(Rectangle())
    }

    /// The needed average, or a chip when the grade is settled either way.
    @ViewBuilder
    private func status(_ row: GradeDetailsRow) -> some View {
        if row.achieved {
            // The marks banked already meet the cutoff, so even zeros on the rest keep it.
            DegreeChip(title: "Locked in", bgColor: Color.mintFill)
        } else if !row.obtainable {
            // Full marks on everything left still falls short of the cutoff.
            DegreeChip(title: "Out of reach", bgColor: Color.tintPink)
        } else {
            VStack(alignment: .trailing, spacing: 0) {
                Text(row.requiredPercent / 100, format: .percent.precision(.fractionLength(0...1)))
                    .font(.fredoka(.title3, .bold))
                    .foregroundStyle(Color.textPrimary)
                Text("needed")
                    .font(.fredoka(.caption))
                    .foregroundStyle(Color.textSecondary)
            }
        }
    }
}

// Shows the card for the first sample course (CSSE1001, which has marked and unmarked work).
private struct GradeTargetsCardPreview: View {
    @Query(sort: \Course.courseCode) private var courses: [Course]
    @State private var grade = 6

    var body: some View {
        if let course = courses.first {
            GradeTargetsCard(course: course, targetGrade: $grade)
                .padding()
        }
    }
}

#Preview {
    GradeTargetsCardPreview()
        .modelContainer(PreviewData.container)
}
