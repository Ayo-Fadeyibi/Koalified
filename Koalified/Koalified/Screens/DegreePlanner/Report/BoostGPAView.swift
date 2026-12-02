//
//  BoostGPAView.swift
//  Koalified
//

import SwiftUI
import SwiftData

/// Boost your GPA: what it takes to reach the target, and three tips.
struct BoostGPAView: View {
    @Query(sort: \Report.importedAt, order: .reverse) private var reports: [Report]
    private let degree = DegreeSettings()
    private var targetGPA: Double { degree.targetGPA }
    private var totalUnits: Int { degree.totalUnits }

    @Binding var path: NavigationPath

    var body: some View {
        DegreeScreen(title: "Boost your GPA") {
//            if let report = reports.first {
//                goalGap(report).appearAnimation(order: 0)
//            }

            TipCard(number: 1,
                    title: "Start big assessments early",
                    message: "Tasks worth 30% or more move your grade the most. Plan them first.",
                    tag: "High impact")
                .appearAnimation(order: 1)

            if let lowest = reports.first?.lowestCourse {
                TipCard(number: 2,
                        title: "Think about repeating \(lowest.courseCode)",
                        message: "A \(lowest.rawGrade) is your lowest result. Check your program rules on repeating.",
                        tag: "Worth checking",
                        tagColor: Color.tintAmber)
                    .appearAnimation(order: 2)
            }

            TipCard(number: reports.first?.lowestCourse == nil ? 2 : 3,
                    title: "Check your weights weekly",
                    message: "Use the Calculator to see what each mark needs to hit your target.",
                    tag: "Quick win")
                .appearAnimation(order: 3)

            SecondaryButton(title: "Try the what-if planner") {
                path.append(CoursesDestination.whatIf)
            }
        }
    }

    @ViewBuilder
    private func goalGap(_ report: Report) -> some View {
        let remaining = max(totalUnits - report.unitsDone, 0)
        PlainCard(bgColor: Color.tintMint) {
            VStack(spacing: 12) {
                DegreeSectionLabel("To reach \(targetGPA.formatted(.number.precision(.fractionLength(1))))")

                if let needed = report.requiredAverage(for: targetGPA, totalUnits: totalUnits) {
                    if needed > 7 {
                        Text("\(targetGPA.formatted(.number.precision(.fractionLength(1)))) is out of reach with \(remaining) units left.")
                            .font(.fredoka(.title3, .semibold))
                            .foregroundStyle(Color.textPrimary)
                        Text("Try a lower target on Set your goal.")
                            .secondaryTextStyling()
                    } else {
                        Text("Average about \(max(needed, 1).formatted(.number.precision(.fractionLength(1)))) across your remaining \(remaining) units.")
                            .font(.fredoka(.title3, .semibold))
                            .foregroundStyle(Color.textPrimary)
                        Text("That means \(gradeMix(for: needed)) from here.")
                            .secondaryTextStyling()
                    }
                } else {
                    Text("You've finished all \(totalUnits) units.")
                        .font(.fredoka(.title3, .semibold))
                        .foregroundStyle(Color.textPrimary)
                }
            }
            .centredInCard()
        }
    }
}

/// A numbered tip with a short explanation and a tag chip.
private struct TipCard: View {
    let number: Int
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    let tag: LocalizedStringKey
    var tagColor: Color = Color.tintMint

    var body: some View {
        PlainCard {
            HStack(spacing: 10) {
                Text(number, format: .number)
                    .font(.fredoka(.caption, .semibold))
                    .foregroundStyle(Color.textPrimary)
                    .frame(width: 24, height: 24)
                    .background(Color.tintMint, in: Circle())
                    .overlay(Circle().strokeBorder(Color.inkBorder, lineWidth: 1.5))
                    .accessibilityHidden(true)

                Text(title)
                    .font(.fredoka(.callout, .semibold))
                    .foregroundStyle(Color.textPrimary)
            }

            Text(message)
                .secondaryTextStyling()

            DegreeChip(title: tag, bgColor: tagColor)
                .textCase(.uppercase)
        }
    }
}

#Preview {
    NavigationStack {
        BoostGPAView(path: .constant(NavigationPath()))
    }
    .modelContainer(PreviewData.container)
}
