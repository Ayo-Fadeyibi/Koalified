//
//  SetGoalView.swift
//  Koalified
//

import SwiftUI
import SwiftData

/// Set your goal: pick a target GPA and see roughly what grades it takes.
/// Reached from "Start with a goal", so there may be no report yet.
struct SetGoalView: View {
    @Query(sort: \Report.importedAt, order: .reverse) private var reports: [Report]
    private let degree = DegreeSettings()
    private var targetGPA: Double { degree.targetGPA }
    private var totalUnits: Int { degree.totalUnits }

    @Binding var path: NavigationPath

    var body: some View {
        DegreeScreen(title: "Set your goal") {
            Text("Pick a GPA to aim for. We'll show what it takes in each course.")
                .secondaryTextStyling()
                .appearAnimation(order: 0)

            programCard.appearAnimation(order: 1)
            targetCard.appearAnimation(order: 2)
            whatItTakes.appearAnimation(order: 3)

            DegreeInfoCard(title: "You can change this later",
                           message: "Once you have results, Koalified switches to your real GPA.")
                .appearAnimation(order: 4)

            SecondaryButton(title: "Start tracking") {
                path.append(CoursesDestination.semesterTracker)
            }
        }
    }

    // MARK: - Program

    private var programCard: some View {
        PlainCard {
            DegreeSectionLabel("Your program")

            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(reports.first?.programName ?? String(localized: "Your degree"))
                        .font(.fredoka(.callout, .semibold))
                        .foregroundStyle(Color.textPrimary)
                    Text("\(totalUnits) units")
                        .font(.fredoka(.caption))
                        .foregroundStyle(Color.textSecondary)
                }
                Spacer(minLength: 0)
                TotalUnitsMenu(title: "Change")
            }
        }
    }

    // MARK: - Target

    private var targetCard: some View {
        PlainCard {
            VStack(alignment: .leading, spacing: 12) {
                DegreeSectionLabel("Target GPA")
                BigNumber(value: targetGPA.formatted(.number.precision(.fractionLength(1))), suffix: "/ 7.0")
                    .centredInCard()

                HStack(spacing: 8) {
                    ForEach(DegreePlan.targetChoices, id: \.self) { choice in
                        Button {
                            degree.plan.targetGPA = choice
                        } label: {
                            Text(choice, format: .number.precision(.fractionLength(1)))
                                .font(.fredoka(.subheadline, .semibold))
                                .foregroundStyle(Color.textPrimary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(targetGPA == choice ? Color.mintFill : Color.cardSurface,
                                            in: RoundedRectangle(cornerRadius: Layout.radiusCard))
                                .overlay(RoundedRectangle(cornerRadius: Layout.radiusCard)
                                    .strokeBorder(Color.inkBorder, lineWidth: 2))
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(targetGPA == choice ? .isSelected : [])
                    }
                }
                .sensoryFeedback(.selection, trigger: targetGPA)
            }
        }
    }

    // MARK: - What it takes

    private var whatItTakes: some View {
        let grade = Int(targetGPA.rounded(.down))
        let cutoff = uqGradeCutoffs.first { $0.grade == grade }?.cutoff ?? 0
        let nextCutoff = uqGradeCutoffs.first { $0.grade == grade + 1 }?.cutoff

        return PlainCard {
            VStack(alignment: .leading, spacing: 12) {
                DegreeSectionLabel("What it takes")
                Text(targetGPA == 7 ? "Grade 7 in every course" : "Mostly grade \(grade)")
                    .font(.fredoka(.title3, .semibold))
                    .foregroundStyle(Color.textPrimary)

                if let nextCutoff, targetGPA > Double(grade) {
                    Text("That is \(Int(cutoff))% or more in every course, with about half at \(Int(nextCutoff))% or more.")
                        .secondaryTextStyling()
                } else {
                    Text("That is \(Int(cutoff))% or more in most courses.")
                        .secondaryTextStyling()
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        SetGoalView(path: .constant(NavigationPath()))
    }
    .modelContainer(PreviewData.container)
}
