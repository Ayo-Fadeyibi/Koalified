//
//  DegreePlanView.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 28/11/2026.
//

import SwiftUI
import SwiftData

/// The Courses tab's "Degree plan" segment: import a UQ studies report or start with a goal GPA.
/// Once a report is saved, its results card replaces the import option; once a goal is set, its card
/// shows how it's going instead of the start option.
struct DegreePlanView: View {
    @Binding var path: NavigationPath

    @Query private var courses: [Course]
    @Query(sort: \Report.importedAt, order: .reverse) private var reports: [Report]
    @Query private var semesterGoals: [SemesterGoal]

    private var current: [Course] { courses.currentSemester }
    private var semesterGoal: SemesterGoal? { semesterGoals.goal(for: current) }
    private var courseGoals: [Course] { current.filter { $0.goal != nil } }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(reports.isEmpty
                         ? "Track your GPA across your whole degree. Pick the option that fits where you are."
                         : "Your degree at a glance. Tap a card for the details.")
                        .secondaryTextStyling()
                        .appearAnimation(order: 0)

                    if let report = reports.first {
                        DegreeResultsCard(report: report, path: $path).appearAnimation(order: 1)
                    } else {
                        importOption.appearAnimation(order: 1)
                    }

                    if semesterGoal == nil && courseGoals.isEmpty {
                        goalOption.appearAnimation(order: 2)
                    } else {
                        goalsHeading.appearAnimation(order: 2)
                        if let semesterGoal {
                            semesterGoalOption(semesterGoal).appearAnimation(order: 2)
                        }
                        if !courseGoals.isEmpty {
                            courseGoalsOption.appearAnimation(order: 3)
                        }
                    }

                    // Courses runs behind the tab bar, so let the last card scroll clear of it
                    Color.clear.frame(height: 140)
                }
            }
            .scrollIndicators(.hidden)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: - Import

    private var importOption: some View {
        NavigationLink(value: CoursesDestination.importReport) {
            PlainCard {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Have a studies report")
                            .font(.fredoka(.caption, .semibold))
                            .textCase(.uppercase)
                            .kerning(0.5)
                            .foregroundStyle(Color.textPrimary)

                        OptionText(title: "Import my results",
                                   message: "Get GPA analytics and tips from your UQ studies report.")
                    }

                    Spacer(minLength: 0)
                    OptionChevron()
                }
            }
        }
        .buttonStyle(.pressable(scale: 0.98))
    }

    // MARK: - Goal

    private var goalOption: some View {
        NavigationLink(value: CoursesDestination.setGoal) {
            PlainCard(bgColor: Color.tintMint) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 8) {
                        PlainPill(title: "First semester?",
                                  horizontalPadding: 12,
                                  verticalPadding: 6)
                            .textCase(.uppercase)

                        OptionText(title: "Start with a goal",
                                   message: "No results yet? Set a target GPA and plan your semester.")
                    }

                    Spacer(minLength: 0)
                    OptionChevron()
                }
            }
        }
        .buttonStyle(.pressable(scale: 0.98))
    }

    /// "Your goals" with a + to add the kind of goal that hasn't been set yet. Hidden once both are set.
    private var goalsHeading: some View {
        HStack {
            DegreeSectionLabel("Your goals")
            Spacer(minLength: 0)
            if semesterGoal == nil || courseGoals.isEmpty {
                NavigationLink(value: CoursesDestination.setGoal) {
                    Image(systemName: "plus")
                        .font(.body.bold())
                        .foregroundStyle(Color.textPrimary)
                        .frame(width: 40, height: 40)
                        .background(Color.cardSurface, in: Circle())
                        .overlay(Circle().strokeBorder(Color.inkBorder, lineWidth: 2))
                        .contentShape(Circle())
                }
                .buttonStyle(.pressable)
                .accessibilityLabel("Add a goal")
            }
        }
        .padding(.top, 8)
    }

    private func semesterGoalOption(_ goal: SemesterGoal) -> some View {
        GoalOptionCard(destination: .goalContent(.semester),
                       pill: "Semester goal",
                       title: "Aiming for \(goal.targetGPA.formatted(.number.precision(.fractionLength(1)))) GPA",
                       message: goalProgressLine(current: current.liveGPA, target: goal.targetGPA,
                                                 prefix: String(localized: "Average so far")))
    }

    private var courseGoalsOption: some View {
        let onTrack = courseGoals.filter(\.isOnTrackForGoal).count
        return GoalOptionCard(destination: .goalContent(.course),
                              pill: "Course goals",
                              title: courseGoals.count == 1 ? "1 course goal" : "\(courseGoals.count) course goals",
                              message: String(localized: "\(onTrack) of \(courseGoals.count) on track"))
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

/// An option's bold title with a short explanation underneath.
private struct OptionText: View {
    let title: LocalizedStringKey
    let message: Text

    init(title: LocalizedStringKey, message: LocalizedStringKey) {
        self.title = title
        self.message = Text(message)
    }

    /// For a message that's already been localised, e.g. one with numbers worked out in code.
    init(title: LocalizedStringKey, message: String) {
        self.title = title
        self.message = Text(message)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.fredoka(.title3, .bold))
                .foregroundStyle(Color.textPrimary)

            message
                .secondaryTextStyling()
                .multilineTextAlignment(.leading)
        }
    }
}

/// Trailing chevron showing the card pushes another screen.
private struct OptionChevron: View {
    var body: some View {
        Image(systemName: "chevron.right")
            .font(.body.bold())
            .foregroundStyle(Color.textPrimary)
            .accessibilityHidden(true)
    }
}

#Preview {
    NavigationStack {
        DegreePlanView(path: .constant(NavigationPath()))
    }
}
