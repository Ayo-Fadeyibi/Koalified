//
//  GradeBreakdown.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 1/12/2026.
//

import SwiftUI

struct GradeBreakdown: View {
    
    let course: Course?
    /// Shows an Edit button in the header when set, e.g. to open the course and change its marks.
    var onEdit: (() -> Void)? = nil
    
    private func assessments() -> [AssessmentItem] {
        course?.assessments ?? []
    }
    
    
    
    var body: some View {
        
        VStack(alignment: .leading, spacing: 16) {
            PlainCard {
                HStack {
                    Text("Grade Breakdown")
                        .font(.fredoka(.body, .bold))
                        .foregroundStyle(Color.textPrimary)
                    Spacer()
                    if let onEdit {
                        PlainPillButton(title: "Edit", systemImage: "square.and.pencil", bgColor: Color.mintFill,
                                        horizontalPadding: 10, verticalPadding: 4, action: onEdit)
                            .accessibilityLabel("Edit recorded marks")
                    }
                }

                Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 12) {
                    GridRow {
                        Text("Assessment")
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text("Weight")
                            .gridColumnAlignment(.trailing)
                        Text("Grade")
                            .gridColumnAlignment(.trailing)
                    }
                    .font(.fredoka(.caption, .medium))
                    .foregroundStyle(Color.textSecondary)

                    Rectangle()
                        .fill(Color.inkBorder)
                        .frame(height: 1)
                        .gridCellUnsizedAxes(.horizontal)

                    ForEach(assessments()) { assessment in
                        GridRow(alignment: .top) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(assessment.title)
                                    .foregroundStyle(Color.textPrimary)
                                if let score = assessment.markScore, let outOf = assessment.markOutOf {
                                    Text("\(score, format: .number) / \(outOf, format: .number)")
                                        .font(.fredoka(.caption, .medium))
                                        .foregroundStyle(Color.textSecondary)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)

                            Text(assessment.weightLabel)
                                .foregroundStyle(Color.textSecondary)

                            if let assessmentMark = assessment.mark {
                                Text(assessmentMark / 100, format: .percent.precision(.fractionLength(0...2)))
                                    .foregroundStyle(Color.textPrimary)
                            } else {
                                Text("—")
                                    .foregroundStyle(Color.textSecondary)
                            }
                        }
                        .font(.fredoka(.subheadline, .medium))
                    }
                }

            }
        }
        .containerStyling()
        
    }
}

#Preview {
    let assignment = AssessmentItem(title: "Assignment 1", weight: 20, dueDate: .now, mark: 85)
    assignment.markScore = 17
    assignment.markOutOf = 20

    let quiz = AssessmentItem(title: "Quiz", weight: 15, dueDate: .now, mark: 90)
    quiz.markScore = 9
    quiz.markOutOf = 10

    let exam = AssessmentItem(title: "Final exam", weight: 40, dueDate: .now)

    let course = Course(courseCode: "MATH1052", title: "Calculus II", term: .S1, year: 2026, color: .blue)
    course.assessments = [assignment, quiz, exam]

    return GradeBreakdown(course: course)
}
