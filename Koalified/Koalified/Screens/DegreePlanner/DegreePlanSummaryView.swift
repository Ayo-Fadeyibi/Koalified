//
//  DegreePlanSummaryView.swift
//  Koalified
//

import SwiftUI
import SwiftData
import Charts

/// The Courses tab's "Degree plan" segment once a report has been imported: degree GPA with GPA by
/// semester as bars, progress, and links to the other degree plan screens.
struct DegreePlanSummaryView: View {
    let report: Report
    @Binding var path: NavigationPath
    @Environment(\.modelContext) private var modelContext
    private let degree = DegreeSettings()

    @State private var showDeleteConfirm = false
    private var totalUnits: Int { degree.totalUnits }

    private var targetGPA: Double { degree.targetGPA }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Layout.sectionSpacing) {
                summaryCard.appearAnimation(order: 0)

                action("See full analytics", to: .gpaAnalytics).appearAnimation(order: 1)
                action("Ways to lift your GPA", to: .boostGPA).appearAnimation(order: 2)
                action("Your semester", to: .semesterTracker).appearAnimation(order: 3)
                action("What-if planner", to: .whatIf).appearAnimation(order: 4)
                action("Degree roadmap", to: .roadmap).appearAnimation(order: 5)
                action("Change your goal", to: .setGoal).appearAnimation(order: 6)
                action("Update from mySI-net", to: .mySINet).appearAnimation(order: 7)

                PrimaryButton(title: "Delete studies report", action: { showDeleteConfirm = true },
                              bgColor: Color.redFill)
                    .padding(.top, 8)
                    .appearAnimation(order: 8)

                // Courses runs behind the tab bar, so let the last card scroll clear of it
                Color.clear.frame(height: 140)
            }
        }
        .scrollIndicators(.hidden)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .confirmationDialog("Delete studies report", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("Delete", role: .destructive, action: deleteReport)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Your results and GPA history will be removed from this phone. Your goal and planned courses stay. You can import the report again any time.")
        }
    }

    /// Removes the imported report. The segment then shows the Degree plan start screen again.
    private func deleteReport() {
        withAnimation(.snappy) {
            try? modelContext.delete(model: Report.self)
            try? modelContext.save()
        }
    }

    // MARK: - Summary

    /// Degree GPA on top, GPA by semester as bars against the target, then units progress.
    private var summaryCard: some View {
        PlainCard {
            VStack(spacing: 12) {
                DegreeSectionLabel("Degree GPA · \(report.programName)")

                BigNumber(value: report.cgpa.formatted(.number.precision(.fractionLength(2))), suffix: "/ 7.0")
                semesterBars

                UnitsProgress(done: report.unitsDone, total: totalUnits)
            }
            .centredInCard()
        }
    }

    /// One bar per semester: mint when it reached the target, amber when it didn't.
    private var semesterBars: some View {
        let points = report.gpaBySemester
        return Chart {
            ForEach(points) { point in
                BarMark(x: .value("Semester", shortLabel(point)), y: .value("GPA", point.gpa), width: .ratio(0.6))
                    .foregroundStyle(point.gpa >= targetGPA ? Color.mintFill : Color.tintAmber)
                    .clipShape(UnevenRoundedRectangle(topLeadingRadius: 6, topTrailingRadius: 6))
                    .annotation(position: .top) {
                        Text(point.gpa, format: .number.precision(.fractionLength(1)))
                            .font(.fredoka(.caption2, .semibold))
                            .foregroundStyle(Color.textPrimary)
                    }
                    .accessibilityLabel(Text("\(point.term.label) \(String(point.year))"))
                    .accessibilityValue(Text(point.gpa, format: .number.precision(.fractionLength(1))))
            }

            RuleMark(y: .value("Target", targetGPA))
                .foregroundStyle(Color.greenDeep)
                .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
        }
        .chartYScale(domain: 0...7)
        .chartYAxis(.hidden)
        .chartXAxis {
            AxisMarks { _ in
                AxisValueLabel()
                    .font(.fredoka(.caption2, .semibold))
            }
        }
        .frame(height: 130)
    }

    /// "S1 '24", "Sum '25".
    private func shortLabel(_ point: SemesterGPA) -> String {
        let term = point.term == .S3 ? String(localized: "Sum") : point.term.rawValue
        return "\(term) '\(String(point.year).suffix(2))"
    }

    // MARK: - Actions

    private func action(_ title: LocalizedStringKey, to destination: CoursesDestination) -> some View {
        SecondaryButton(title: title) { path.append(destination) }
    }
}

/// Loads the sample report for the preview; a `@Query` in the preview body itself runs before
/// `.modelContainer` is applied and finds nothing.
private struct SummaryPreview: View {
    @Query private var reports: [Report]

    var body: some View {
        if let report = reports.first {
            DegreePlanSummaryView(report: report, path: .constant(NavigationPath()))
        }
    }
}

#Preview {
    SummaryPreview()
        .padding(Layout.screenPadding)
        .background(Color.screenBackground)
        .modelContainer(PreviewData.container)
}
