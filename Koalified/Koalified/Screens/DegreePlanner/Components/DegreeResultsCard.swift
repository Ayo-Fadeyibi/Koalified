//
//  DegreeResultsCard.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 2/12/2026.
//

import SwiftUI
import SwiftData
import Charts

/// The degree plan's results card once a studies report is imported: degree GPA, GPA by semester as bars
/// against the target, and units progress. Tapping it opens GPA analytics; the pills open the other
/// degree plan screens, and the menu updates or deletes the report.
struct DegreeResultsCard: View {
    let report: Report
    @Binding var path: NavigationPath

    @Environment(\.modelContext) private var modelContext
    private let degree = DegreeSettings()

    @State private var showDeleteConfirm = false
    /// Bars grow from zero the first time the card appears.
    @State private var barsShown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var targetGPA: Double { degree.targetGPA }

    private let shortcuts: [(title: LocalizedStringKey, systemImage: String, destination: CoursesDestination)] = [
        ("Lift your GPA", "arrow.up.right", .boostGPA),
        ("Your semester", "calendar", .semesterTracker),
        ("What-if", "slider.horizontal.3", .whatIf),
        ("Roadmap", "map", .roadmap),
    ]

    var body: some View {
        PlainCard {
            HStack {
                DegreeSectionLabel("\(report.programName)")
                    .lineLimit(1)
                Spacer(minLength: 8)
                reportMenu
            }

            Button {
                path.append(CoursesDestination.gpaAnalytics)
            } label: {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .lastTextBaseline) {
                        BigNumber(value: report.cgpa.formatted(.number.precision(.fractionLength(2))), suffix: "/ 7.0")
                        Spacer(minLength: 0)
                        HStack(spacing: 4) {
                            Text("Analytics")
                            Image(systemName: "chevron.right")
                        }
                        .font(.fredoka(.footnote, .semibold))
                        .foregroundStyle(Color.textPrimary)
                    }
                    semesterBars
                    UnitsProgress(done: report.unitsDone, total: degree.totalUnits)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.pressable(scale: 0.98))
            .accessibilityHint("Opens your GPA analytics")

            CardDivider()

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(shortcuts, id: \.destination) { shortcut in
                    PlainPillButton(title: shortcut.title, systemImage: shortcut.systemImage,
                                    horizontalPadding: 10, verticalPadding: 8) {
                        path.append(shortcut.destination)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .confirmationDialog("Delete studies report", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("Delete", role: .destructive, action: deleteReport)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Your results and GPA history will be removed from this phone. Your goal and planned courses stay. You can import the report again any time.")
        }
    }

    // MARK: - Menu

    private var reportMenu: some View {
        Menu {
            // Menu icons follow the tint, not the button's role, and the app's tint is green,
            // so each item sets its own: dark for the update, red to match the Delete text.
            Button("Update from mySI-net", systemImage: "arrow.triangle.2.circlepath") {
                path.append(CoursesDestination.mySINet)
            }
            .tint(Color.textPrimary)
            Divider()
            Button("Delete studies report", systemImage: "trash", role: .destructive) {
                showDeleteConfirm = true
            }
            .tint(.red)
        } label: {
            Image(systemName: "ellipsis")
                .font(.body.weight(.bold))
                .foregroundStyle(Color.textPrimary)
                .frame(width: Layout.minTapTarget, height: Layout.minTapTarget)
                .contentShape(Rectangle())
        }
        // Lets the 44-pt tap area run into the card's padding so the dots sit in line with the edge.
        .padding(.vertical, -6)
        .padding(.trailing, -12)
        .accessibilityLabel("Report options")
    }

    /// Removes the imported report. The card then goes back to offering an import.
    private func deleteReport() {
        withAnimation(.snappy) {
            try? modelContext.delete(model: Report.self)
            try? modelContext.save()
        }
    }

    // MARK: - Chart

    /// One bar per semester: mint when it reached the target, amber when it didn't.
    private var semesterBars: some View {
        Chart {
            ForEach(report.gpaBySemester) { point in
                BarMark(x: .value("Semester", shortLabel(point)), y: .value("GPA", barsShown || reduceMotion ? point.gpa : 0), width: .ratio(0.6))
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
        .frame(height: 100)
        .onAppear {
            guard !barsShown else { return }
            withAnimation(.spring(duration: 0.7, bounce: 0.1).delay(0.3)) { barsShown = true }
        }
    }

    /// "S1 '24", "Sum '25".
    private func shortLabel(_ point: SemesterGPA) -> String {
        let term = point.term == .S3 ? String(localized: "Sum") : point.term.rawValue
        return "\(term) '\(String(point.year).suffix(2))"
    }
}

/// Loads the sample report for the preview; a `@Query` in the preview body itself runs before
/// `.modelContainer` is applied and finds nothing.
private struct ResultsCardPreview: View {
    @Query private var reports: [Report]

    var body: some View {
        if let report = reports.first {
            DegreeResultsCard(report: report, path: .constant(NavigationPath()))
        }
    }
}

#Preview {
    ResultsCardPreview()
        .padding(Layout.screenPadding)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color.screenBackground)
        .modelContainer(PreviewData.container)
}
