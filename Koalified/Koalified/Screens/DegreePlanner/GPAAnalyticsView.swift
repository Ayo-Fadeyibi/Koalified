//
//  GPAAnalyticsView.swift
//  Koalified
//

import SwiftUI
import SwiftData
import Charts

/// Your GPA: cumulative GPA, GPA by semester against the target, degree progress, and best and lowest courses.
struct GPAAnalyticsView: View {
    @Query(sort: \Report.importedAt, order: .reverse) private var reports: [Report]
    private let degree = DegreeSettings()
    private var targetGPA: Double { degree.targetGPA }
    private var totalUnits: Int { degree.totalUnits }

    @Binding var path: NavigationPath

    var body: some View {
        DegreeScreen(title: "Your GPA") {
            if let report = reports.first {
                summaryCard(report).appearAnimation(order: 0)
                chartCard(report).appearAnimation(order: 1)
                bestAndLowest(report).appearAnimation(order: 2)

                SecondaryButton(title: "See ways to lift your GPA") {
                    path.append(CoursesDestination.boostGPA)
                }
                .appearAnimation(order: 3)
            }
        }
    }

    // MARK: - Summary

    /// Heading with the change chip in the top-right corner, the GPA in the middle, then units over the progress bar.
    private func summaryCard(_ report: Report) -> some View {
        PlainCard {
            HStack(alignment: .center) {
                DegreeSectionLabel("Cumulative GPA")
                Spacer(minLength: 8)
                if let change = report.changeSinceLastSemester {
                    GPAChangeChip(change: change)
                }
            }

            BigNumber(value: report.cgpa.formatted(.number.precision(.fractionLength(2))), suffix: "/ 7.0")
                .centredInCard()

            VStack(spacing: 6) {
                Text("\(report.unitsDone)/\(totalUnits) units")
                    .font(.fredoka(.subheadline, .semibold))
                    .foregroundStyle(Color.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                DegreeProgressBar(progress: totalUnits > 0 ? Double(report.unitsDone) / Double(totalUnits) : 0)
            }
        }
    }

    // MARK: - Chart

    private func chartCard(_ report: Report) -> some View {
        let points = report.gpaBySemester
        let values = points.map(\.gpa) + [targetGPA]
        let lower = ((values.min() ?? 4) - 0.3).rounded(.down)
        let upper = min(((values.max() ?? 7) + 0.3).rounded(.up), 7)
        // One axis label per year, under that year's first semester.
        let yearStarts = Dictionary(grouping: points, by: \.year).compactMap { $0.value.min { $0.index < $1.index } }

        return PlainCard {
            DegreeSectionLabel("GPA by semester")
                .centredInCard()

            Chart {
                RuleMark(y: .value("Target", targetGPA))
                    .foregroundStyle(Color.greenDeep)
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                    .annotation(position: .top, alignment: .trailing) {
                        Text("Target")
                            .font(.fredoka(.caption2, .semibold))
                            .textCase(.uppercase)
                            .foregroundStyle(Color.greenDeep)
                    }

                ForEach(points) { point in
                    LineMark(x: .value("Semester", point.index), y: .value("GPA", point.gpa))
                        .foregroundStyle(Color.greenDeep)
                        .lineStyle(StrokeStyle(lineWidth: 2.5))

                    PointMark(x: .value("Semester", point.index), y: .value("GPA", point.gpa))
                        .symbol {
                            Circle()
                                .fill(point.index == points.count - 1 ? Color.mintFill : Color.cardSurface)
                                .strokeBorder(Color.inkBorder, lineWidth: 1.5)
                                .frame(width: point.index == points.count - 1 ? 14 : 10)
                        }
                        .annotation(position: .top) {
                            Text(point.gpa, format: .number.precision(.fractionLength(1)))
                                .font(.fredoka(.caption2, .semibold))
                                .foregroundStyle(Color.textPrimary)
                        }
                        .accessibilityLabel(Text("\(point.term.label) \(String(point.year))"))
                        .accessibilityValue(Text(point.gpa, format: .number.precision(.fractionLength(1))))
                }
            }
            .chartYScale(domain: lower...upper)
            // Extra room on the right so the "Target" label clears the latest point.
            .chartXScale(domain: -0.5...(Double(max(points.count, 1)) + 0.3))
            .chartXAxis {
                AxisMarks(values: yearStarts.map(\.index)) { value in
                    AxisValueLabel {
                        if let index = value.as(Int.self), let point = points.first(where: { $0.index == index }) {
                            Text(String(point.year))
                                .font(.fredoka(.caption, .semibold))
                                .foregroundStyle(Color.textSecondary)
                        }
                    }
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading, values: .stride(by: 0.5)) { _ in
                    AxisGridLine().foregroundStyle(Color.textSecondary.opacity(0.25))
                    AxisValueLabel().font(.fredoka(.caption2))
                }
            }
            .frame(height: 150)
        }
    }

    // MARK: - Best and lowest

    private func bestAndLowest(_ report: Report) -> some View {
        HStack(alignment: .top, spacing: 12) {
            if let best = report.bestCourse {
                courseResult("Best", course: best, bgColor: Color.tintMint)
            }
            if let lowest = report.lowestCourse {
                courseResult("Lowest", course: lowest, bgColor: Color.tintPink)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    /// The grade as a big badge, so it reads at a glance, with the course under it.
    private func courseResult(_ label: LocalizedStringKey, course: CourseMark, bgColor: Color) -> some View {
        PlainCard {
            VStack(spacing: 8) {
                DegreeSectionLabel(label)
                Text(course.rawGrade)
                    .font(.fredoka(.largeTitle, .bold))
                    .foregroundStyle(Color.textPrimary)
                    .frame(width: 60, height: 60)
                    .background(bgColor, in: Circle())
                    .overlay(Circle().strokeBorder(Color.inkBorder, lineWidth: 2))
                Text(course.courseCode)
                    .font(.fredoka(.callout, .semibold))
                    .foregroundStyle(Color.textPrimary)
                if let title = course.courseTitle {
                    Text(title)
                        .font(.fredoka(.caption))
                        .foregroundStyle(Color.textSecondary)
                        .lineLimit(2)
                }
            }
            .centredInCard()
            // Fill the row's height so Best and Lowest match.
            .frame(maxHeight: .infinity, alignment: .top)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("\(Text(label)): \(course.courseCode), grade \(course.rawGrade)"))
        }
    }
}

/// "+0.2 vs last semester".
struct GPAChangeChip: View {
    let change: Double

    var body: some View {
        DegreeChip(title: "\(change.formatted(.number.precision(.fractionLength(1)).sign(strategy: .always()))) vs last semester",
                   bgColor: change >= 0 ? Color.tintMint : Color.tintPink)
    }
}

#Preview {
    NavigationStack {
        GPAAnalyticsView(path: .constant(NavigationPath()))
    }
    .modelContainer(PreviewData.container)
}
