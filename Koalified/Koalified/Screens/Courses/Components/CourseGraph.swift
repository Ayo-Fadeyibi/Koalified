//
//  CourseGraph.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 24/11/2026.
//

import SwiftUI
import SwiftData
import Charts

struct ChartPoint: Identifiable {
    let index: Int
    let label: String
    let value: Double
    let isMarked: Bool
    var id: Int { index }   // also fixes the UUID flicker
}

struct CourseGraph: View {
    
    let course: Course

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Flips to true the first time the card scrolls into view, which kicks off the entrance animation.
    @State private var hasAppeared = false

    private var hasMarks: Bool {
        course.assessments.contains { $0.mark != nil }
    }

    /// One point per assessment in due order, valued at the weighted average of the marks so far.
    /// Unmarked assessments carry the current average forward as a projection.
    private var chartPoints: [ChartPoint] {
        var markWeight = 0.0   // sum of mark × weight
        var weight = 0.0       // sum of weight

        return course.assessments.sorted { $0.dueDate < $1.dueDate }.enumerated().map { index, assessment in
            if let mark = assessment.mark {
                markWeight += mark * assessment.weight
                weight += assessment.weight
            }
            let average = weight > 0 ? markWeight / weight : 0
            return ChartPoint(index: index, label: assessment.title, value: average, isMarked: assessment.mark != nil)
        }
    }
    
    private static let passMark = 50.0

    /// Where the course ends up if every unmarked assessment matches the current average.
    private var projectedFinal: Double {
        chartPoints.last?.value ?? 0
    }

    private var projectedGrade: Int {
        // Use the same rounded percent the headline shows, so "about 45%" never reads as Grade 2.
        let shown = projectedFinal.rounded()
        return uqGradeCutoffs.last { shown >= $0.cutoff }?.grade ?? 1
    }

    /// Chip fill behind the grade: pink for a fail, amber for a bare pass, plain for a 5, mint for a 6 or 7.
    /// The grade text itself stays ink, so it keeps its contrast on every fill and in dark mode.
    private var gradeTint: Color {
        switch projectedGrade {
        case ...3: Color.tintPink
        case 4: Color.tintAmber
        case 5: Color.cardSurface
        default: Color.tintMint
        }
    }

    private var markedCount: Int {
        chartPoints.filter(\.isMarked).count
    }

    /// Bottom of the y-axis: the pass line, unless a point falls below it.
    private var yLowerBound: Double {
        let lowest = chartPoints.map(\.value).min() ?? Self.passMark
        return min(Self.passMark, (lowest / 10).rounded(.down) * 10)
    }

    /// Before the entrance animation, every point sits on the bottom of the chart; it then springs up to its value.
    private func plotted(_ p: ChartPoint) -> Double {
        hasAppeared ? p.value : yLowerBound
    }

    private var entranceAnimation: Animation {
        reduceMotion ? .easeInOut(duration: 0.2) : .spring(response: 0.7, dampingFraction: 0.75)
    }

    /// Used when a mark is added or edited, so the line glides to its new shape.
    private var updateAnimation: Animation {
        reduceMotion ? .easeInOut(duration: 0.2) : .snappy(duration: 0.4)
    }

    var body: some View {

        PlainCard {
            CardSectionHeader(
                title: "Projected grade",
                subtitle: hasMarks ? Text("If you keep this pace") : nil
            )

            if hasMarks {
                // The percentage counts up from the chart floor on entrance and rolls when marks change.
                let shownPercent = Int((hasAppeared ? projectedFinal : yLowerBound).rounded())
                HStack(alignment: .firstTextBaseline, spacing: Layout.spaceS) {
                    Text("Grade \(projectedGrade)")
                        .font(.fredoka(.title2, .bold))
                        .foregroundStyle(Color.textPrimary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(gradeTint, in: Capsule())
                        .overlay(Capsule().strokeBorder(Color.inkBorder, lineWidth: Layout.borderWidth))
                        .contentTransition(.numericText(value: Double(projectedGrade)))

                    Text("about \(shownPercent, format: .percent)")
                        .font(.fredoka(.title2, .semibold))
                        .monospacedDigit()
                        .foregroundStyle(Color.textPrimary)
                        .contentTransition(.numericText(value: Double(shownPercent)))
                }
                .animation(updateAnimation, value: projectedGrade)
                .accessibilityElement(children: .combine)

                chart

                legend
            } else {
                HStack(alignment: .top, spacing: Layout.spaceM) {
                    Image(systemName: "chart.line.uptrend.xyaxis")
                        .font(.title2)
                        .foregroundStyle(Color.textSecondary)
                        .accessibilityHidden(true)
                    Text("No marks yet. Add a mark to see your projected grade.")
                        .font(.fredoka(.subheadline))
                        .foregroundStyle(Color.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        // Run the entrance once, when at least half the card is on screen.
        .onScrollVisibilityChange(threshold: 0.5) { isVisible in
            guard isVisible, !hasAppeared else { return }
            withAnimation(entranceAnimation) { hasAppeared = true }
        }
        // Marks added or edited elsewhere: animate the chart into its new shape.
        .animation(updateAnimation, value: chartPoints.map(\.value))
    }

    /// A key for the two lines plus how many assessments are marked, replacing a long explanatory sentence.
    private var legend: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Layout.spaceL) { legendItems }
            VStack(alignment: .leading, spacing: Layout.spaceXS) { legendItems }
        }
        .font(.fredoka(.caption, .medium))
        .foregroundStyle(Color.textSecondary)
    }

    @ViewBuilder
    private var legendItems: some View {
        legendLine(dashed: false, label: "Your marks")
        if chartPoints.contains(where: { !$0.isMarked }) {
            legendLine(dashed: true, label: "Projection")
        }
        Text("\(markedCount) of \(chartPoints.count) marked")
            .monospacedDigit()
    }

    private func legendLine(dashed: Bool, label: LocalizedStringKey) -> some View {
        HStack(spacing: 6) {
            Path { path in
                path.move(to: CGPoint(x: 0, y: 1.5))
                path.addLine(to: CGPoint(x: 18, y: 1.5))
            }
            .stroke(Color.textPrimary, style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: dashed ? [4, 3] : []))
            .frame(width: 18, height: 3)
            .accessibilityHidden(true)
            Text(label)
        }
    }

    private var chart: some View {
        let marked = chartPoints.filter(\.isMarked)
        let projected = chartPoints.filter { !$0.isMarked }
        // The dashed line starts from the last real mark so the two lines join up.
        let dashed = (marked.last.map { [$0] } ?? []) + projected
        let finalIndex = chartPoints.last?.index

        return Chart {
            RuleMark(y: .value("Pass", Self.passMark))
                .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 5]))
                .foregroundStyle(Color.textSecondary.opacity(0.6))

            ForEach(marked) { p in
                LineMark(x: .value("Assessment", Double(p.index)), y: .value("Percent", plotted(p)),
                         series: .value("Type", "Marked"))
                    .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                    .foregroundStyle(Color.textPrimary)
            }

            if projected.isEmpty == false {
                ForEach(dashed) { p in
                    LineMark(x: .value("Assessment", Double(p.index)), y: .value("Percent", plotted(p)),
                             series: .value("Type", "Projected"))
                        .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round, dash: [8, 6]))
                        .foregroundStyle(Color.textPrimary)
                }
            }

            ForEach(chartPoints) { p in
                let isFinal = p.index == finalIndex
                PointMark(x: .value("Assessment", Double(p.index)), y: .value("Percent", plotted(p)))
                    .symbol {
                        pointSymbol(isMarked: p.isMarked, isFinal: isFinal)
                    }
                    .annotation(position: .top, alignment: .trailing, spacing: 10) {
                        if isFinal {
                            Text("≈ \(Int(p.value.rounded()), format: .percent)")
                                .font(.system(.footnote, design: .monospaced).weight(.bold))
                                .foregroundStyle(Color.textPrimary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Color.tintAmber, in: Capsule())
                                .overlay(Capsule().strokeBorder(Color.inkBorder, lineWidth: 2))
                                .contentTransition(.numericText(value: p.value))
                                // Pops in once the line has risen, rather than riding up with it.
                                .opacity(hasAppeared ? 1 : 0)
                                .scaleEffect(hasAppeared || reduceMotion ? 1 : 0.6, anchor: .bottomTrailing)
                                .animation(entranceAnimation.delay(reduceMotion ? 0 : 0.45), value: hasAppeared)
                        }
                    }
            }
        }
        .chartYScale(domain: yLowerBound...100)
        // Padding keeps the first and last dots (and their labels) from being clipped.
        .chartXScale(domain: -0.4...(Double(max(chartPoints.count - 1, 1)) + 0.4))
        .chartYAxis {
            AxisMarks(position: .leading, values: [75, 100]) { _ in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 1.5))
                    .foregroundStyle(Color.textSecondary.opacity(0.25))
                AxisValueLabel()
                    .font(.system(.caption, design: .monospaced).weight(.bold))
                    .foregroundStyle(Color.textSecondary)
            }
            AxisMarks(position: .leading, values: [Self.passMark]) { _ in
                AxisValueLabel {
                    Text("PASS")
                        .font(.system(.caption, design: .monospaced).weight(.bold))
                        .foregroundStyle(Color.textSecondary)
                }
            }
        }
        // Built-in x-axis labels won't centre under their points, so they're drawn in the overlay instead.
        .chartXAxis(.hidden)
        .chartOverlay { proxy in
            GeometryReader { geo in
                if let plotAnchor = proxy.plotFrame {
                    let plot = geo[plotAnchor]
                    ForEach(chartPoints) { p in
                        if let x = proxy.position(forX: Double(p.index)) {
                            Text(p.label)
                                .font(.system(.footnote, design: .monospaced).weight(.bold))
                                .foregroundStyle(Color.textPrimary)
                                // Long titles wrap within their own column instead of overlapping neighbours.
                                .lineLimit(2)
                                .multilineTextAlignment(.center)
                                .frame(width: 76, height: 36, alignment: .top)
                                .position(x: plot.minX + x, y: plot.maxY + 26)
                        }
                    }
                }
            }
        }
        .frame(height: 180)
        // Room below the plot for the overlay's labels.
        .padding(.bottom, 44)
        .padding(.top, 8)
    }

    /// Solid ink dot for marks, hollow dot for projections, larger mint dot for the final projection.
    @ViewBuilder
    private func pointSymbol(isMarked: Bool, isFinal: Bool) -> some View {
        if isFinal {
            Circle()
                .fill(Color.brandMint)
                .overlay(Circle().strokeBorder(Color.textPrimary, lineWidth: 3))
                .frame(width: 22, height: 22)
        } else if isMarked {
            Circle()
                .fill(Color.textPrimary)
                .frame(width: 16, height: 16)
        } else {
            Circle()
                .fill(Color.cardSurface)
                .overlay(Circle().strokeBorder(Color.textPrimary, lineWidth: 3))
                .frame(width: 16, height: 16)
        }
    }
}

#Preview {
let course = try! PreviewData.container.mainContext
        .fetch(FetchDescriptor<Course>(predicate: #Predicate { $0.courseCode == "CSSE1001" }))
        .first!

    CourseGraph(course: course)
        .modelContainer(PreviewData.container)
        .mainContainerStyling()
}

/// Builds a one-off course from (title, weight, mark) entries, due a week apart, for previewing edge cases.
@MainActor
private func previewGraph(_ entries: [(String, Double, Double?)]) -> some View {
    let container = try! ModelContainer(
        for: Course.self, ClassSession.self, AssessmentItem.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
    let course = Course(courseCode: "MATH1051", title: "Calculus & Linear Algebra I",
                        term: .S2, year: 2026, color: .blue)
    container.mainContext.insert(course)

    for (offset, entry) in entries.enumerated() {
        let item = AssessmentItem(title: entry.0, weight: entry.1,
                                  dueDate: Date.now.addingTimeInterval(Double(offset) * 86_400 * 7),
                                  mark: entry.2, course: course)
        container.mainContext.insert(item)
    }

    return CourseGraph(course: course)
        .modelContainer(container)
        .mainContainerStyling()
}

#Preview("Failing") {
    previewGraph([
        ("Quiz 1", 10, 42), ("Assignment 1", 15, 35), ("Quiz 2", 10, 38),
        ("Assignment 2", 25, nil), ("Final exam", 40, nil),
    ])
}

#Preview("Mixed") {
    previewGraph([
        ("Quiz 1", 10, 85), ("Assignment 1", 25, 30), ("Quiz 2", 10, 70),
        ("Assignment 2", 15, 25), ("Final exam", 40, nil),
    ])
}

#Preview("Empty") {
    previewGraph([])
}
