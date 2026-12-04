//
//  DegreeGoalsView.swift
//  Koalified
//
//  Opened by the target button on the degree plan: every goal that's been set, and how to add one.
//

import SwiftUI
import SwiftData

struct DegreeGoalsView: View {
    @Query private var courses: [Course]
    @Query private var semesterGoals: [SemesterGoal]
    @Query private var degreeGoals: [DegreeGoal]
    @Query(sort: \Report.importedAt, order: .reverse) private var reports: [Report]

    private var current: [Course] { courses.currentSemester }
    private var semesterGoal: SemesterGoal? { semesterGoals.goal(for: current) }
    private var courseGoals: [Course] { current.filter { $0.goal != nil } }
    private var hasNoGoals: Bool { semesterGoal == nil && courseGoals.isEmpty && degreeGoals.isEmpty }
    /// The set-goal form makes semester and course goals; offer it until both exist.
    private var canAddGoal: Bool { semesterGoal == nil || courseGoals.isEmpty }

    var body: some View {
        DegreeScreen(title: "Your goals") {
            if hasNoGoals {
                PlainCard(bgColor: Color.tintMint) {
                    OptionText(title: "No goals yet",
                               message: "Set a target for your semester or courses and track it here.")
                }
                .appearAnimation(order: 0)
            }

            if let semesterGoal {
                GoalOptionCard(destination: .goalContent(.semester),
                               pill: "Semester goal",
                               title: "Aiming for \(oneDecimal(semesterGoal.targetGPA)) GPA",
                               message: goalProgressLine(current: current.liveGPA, target: semesterGoal.targetGPA,
                                                         prefix: String(localized: "Average so far")))
                    .appearAnimation(order: 0)
            }

            if !courseGoals.isEmpty {
                GoalOptionCard(destination: .goalContent(.course),
                               pill: "Course goals",
                               title: courseGoals.count == 1 ? "1 course goal" : "\(courseGoals.count) course goals",
                               message: String(localized: "\(courseGoals.filter(\.isOnTrackForGoal).count) of \(courseGoals.count) on track"))
                    .appearAnimation(order: 1)
            }

            if let degreeGoal = degreeGoals.first {
                GoalOptionCard(destination: .goalContent(.degree),
                               pill: "Degree goal",
                               title: "Aiming for \(oneDecimal(degreeGoal.targetGPA)) GPA",
                               message: goalProgressLine(current: reports.first?.cgpa, target: degreeGoal.targetGPA,
                                                         prefix: String(localized: "GPA so far")))
                    .appearAnimation(order: 2)
            }
        } footer: {
            if canAddGoal {
                NavigationLink(value: CoursesDestination.setGoal) {
                    Text("Add a goal")
                        .font(.fredoka(.body, .bold))
                        .foregroundStyle(Color.onMint)
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color.mintFill, in: RoundedRectangle(cornerRadius: Layout.radiusLarge))
                        .overlay(RoundedRectangle(cornerRadius: Layout.radiusLarge)
                            .strokeBorder(Color.inkBorder, lineWidth: 2))
                }
                .buttonStyle(.pressable)
            }
        }
    }

    private func oneDecimal(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(1)))
    }
}

/// A goal that's been set: what it's aiming for and how it's going, opening its goal map.
private struct GoalOptionCard: View {
    let destination: CoursesDestination
    let pill: LocalizedStringKey
    let title: LocalizedStringKey
    let message: String

    var body: some View {
        NavigationLink(value: destination) {
            PlainCard(bgColor: Color.tintMint) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 8) {
                        PlainPill(title: pill, horizontalPadding: 12, verticalPadding: 6)
                            .textCase(.uppercase)

                        OptionText(title: title, message: message)
                    }

                    Spacer(minLength: 0)
                    OptionChevron()
                }
            }
        }
        .buttonStyle(.pressable(scale: 0.98))
    }
}

#Preview {
    NavigationStack {
        DegreeGoalsView()
    }
    .modelContainer(PreviewData.container)
}
