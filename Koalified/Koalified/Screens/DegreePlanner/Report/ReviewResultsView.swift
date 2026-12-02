//
//  ReviewResultsView.swift
//  Koalified
//

import SwiftUI
import SwiftData

/// Review results, after a report has been read: the program, a summary, and the first two semesters'
/// grades to check before saving.
struct ReviewResultsView: View {
    @Environment(ImportReport.self) private var report
    @Environment(\.modelContext) private var modelContext
    private let degree = DegreeSettings()
    private var totalUnits: Int { degree.totalUnits }

    /// Called once the report is saved, e.g. to go back to Courses.
    let onSaved: () -> Void

    /// Set once the program's units have been filled in, so coming back to this screen
    /// doesn't undo a change made with Edit.
    @State private var appliedProgramUnits = false

    /// Every semester with courses, including the one in progress.
    private var shownSemesters: [SemesterData] {
        report.semesters.withCourses
    }

    var body: some View {
        DegreeScreen(title: "Review results") {
            Text("We found \(report.courseCount) courses across \(shownSemesters.count) semesters. Check the grades look right.")
                .secondaryTextStyling()
                .appearAnimation(order: 0)

            programCard.appearAnimation(order: 1)
            summaryCard.appearAnimation(order: 2)
            coursesCard.appearAnimation(order: 3)
        } footer: {
            PlainPrimaryButton(title: "Save to degree plan") {
                report.save(in: modelContext)
                report.reset()
                onSaved()
            }
        }
        .onAppear(perform: applyProgramUnits)
    }

    /// Fills in the degree size from the program in the report when it's a known UQ program.
    /// The student can still change it with Edit.
    private func applyProgramUnits() {
        guard !appliedProgramUnits else { return }
        appliedProgramUnits = true
        guard let program = report.programName,
              let units = UQProgramPreset.totalUnits(forProgram: program) else { return }
        degree.plan.totalUnits = units
    }

    // MARK: - Program

    private var programCard: some View {
        PlainCard {
            DegreeSectionLabel("Program found in your report")

            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(report.programName ?? "")
                        .font(.fredoka(.callout, .semibold))
                        .foregroundStyle(Color.textPrimary)
                    Text("\(totalUnits) units to finish the degree · \(report.unitsDone) done")
                        .font(.fredoka(.caption))
                        .foregroundStyle(Color.textSecondary)
                }
                Spacer(minLength: 0)
                TotalUnitsMenu(title: "Edit")
            }
        }
    }

    // MARK: - Summary

    private var summaryCard: some View {
        PlainCard {
            HStack(alignment: .top) {
                summaryColumn(Text(report.cgpa ?? 0, format: .number.precision(.fractionLength(2))), label: "GPA")
                summaryColumn(Text(report.courseCount, format: .number), label: "Courses")
                summaryColumn(Text(report.unitsDone, format: .number), label: "Units")
            }
        }
    }

    private func summaryColumn(_ value: Text, label: LocalizedStringKey) -> some View {
        VStack(spacing: 0) {
            value
                .font(.fredoka(.title, .bold))
                .foregroundStyle(Color.textPrimary)
            Text(label)
                .font(.fredoka(.caption))
                .foregroundStyle(Color.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    // MARK: - Courses

    private var coursesCard: some View {
        PlainCard {
            ForEach(shownSemesters) { semester in
                // Separates each semester from the one above it.
                if semester.id != shownSemesters.first?.id {
                    CardDivider()
                }

                DegreeSectionLabel("\(semester.semester.label), \(String(semester.year))")

                ForEach(semester.courseDetail) { course in
                    DegreeCourseRow(code: course.courseCode, detail: course.courseTitle ?? "") {
                        if course.grade == nil {
                            DegreeChip(title: "In progress", bgColor: Color.cardSurface)
                        } else {
                            DegreeChip(title: "\(course.rawGrade)",
                                       bgColor: Color.gradeTint(Int(course.grade?.gpaPoints ?? 7)))
                        }
                    }
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        ReviewResultsView(onSaved: {})
    }
    .environment(ImportReport())
    .modelContainer(EmptyPreviewData.container)
}
