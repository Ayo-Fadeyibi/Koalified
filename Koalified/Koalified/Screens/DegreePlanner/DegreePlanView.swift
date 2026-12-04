//
//  DegreePlanView.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 28/11/2026.
//

import SwiftUI
import SwiftData

/// The degree plan's first screen. With a studies report: the GPA card, then a grid of planning tools.
/// Without one: the import option, plus a way to start from a goal. Goals live behind the header's target button.
struct DegreePlanView: View {
    @Binding var path: NavigationPath

    @Query private var courses: [Course]
    @Query(sort: \Report.importedAt, order: .reverse) private var reports: [Report]
    @Query private var semesterGoals: [SemesterGoal]
    @Query private var degreeGoals: [DegreeGoal]

    private var current: [Course] { courses.currentSemester }
    private var hasNoGoals: Bool {
        semesterGoals.goal(for: current) == nil && !current.contains { $0.goal != nil } && degreeGoals.isEmpty
    }

    private struct Tool: Identifiable {
        let title: LocalizedStringKey
        let systemImage: String
        let tint: Color
        let destination: CoursesDestination
        var id: CoursesDestination { destination }
    }

    private let tools = [
        Tool(title: "Lift your GPA", systemImage: "arrow.up.right", tint: .tintMint, destination: .boostGPA),
        Tool(title: "Your semester", systemImage: "calendar", tint: .tintAmber, destination: .semesterTracker),
        Tool(title: "What-if", systemImage: "slider.horizontal.3", tint: .tintLavender, destination: .whatIf),
        Tool(title: "Roadmap", systemImage: "map", tint: .tintPink, destination: .roadmap),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let report = reports.first {
                    DegreeResultsCard(report: report, path: $path)
                        .appearAnimation(order: 0)

                    // The header has no goals button until there's a goal, so this is where the first one starts.
                    if hasNoGoals {
                        firstGoalOption.appearAnimation(order: 1)
                    }

                    DegreeSectionLabel("Tools")
                        .padding(.top, 8)
                        .appearAnimation(order: 1)

                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
                        ForEach(tools) { tool in toolTile(tool) }
                    }
                    .appearAnimation(order: 2)
                } else {
                    Text("Track your GPA across your whole degree. Pick the option that fits where you are.")
                        .secondaryTextStyling()
                        .appearAnimation(order: 0)

                    importOption.appearAnimation(order: 1)

                    if hasNoGoals {
                        goalOption.appearAnimation(order: 2)
                    }
                }

                // Lets the last item scroll clear of the bottom edge
                Color.clear.frame(height: 120)
            }
        }
        .scrollIndicators(.hidden)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: - Tools

    private func toolTile(_ tool: Tool) -> some View {
        Button {
            path.append(tool.destination)
        } label: {
            VStack(alignment: .leading, spacing: 16) {
                Image(systemName: tool.systemImage)
                    .font(.system(size: 17, weight: .bold))
                    .frame(width: 40, height: 40)
                    .background(Color.cardSurface, in: Circle())
                    .overlay(Circle().strokeBorder(Color.inkBorder, lineWidth: Layout.borderWidth))
                    .accessibilityHidden(true)

                Text(tool.title)
                    .font(.fredoka(.subheadline, .bold))
                    .multilineTextAlignment(.leading)
            }
            .foregroundStyle(Color.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Layout.spaceL)
            .background(tool.tint, in: RoundedRectangle(cornerRadius: Layout.radiusCard))
            .overlay(RoundedRectangle(cornerRadius: Layout.radiusCard)
                .strokeBorder(Color.inkBorder, lineWidth: Layout.borderWidth))
        }
        .buttonStyle(.pressable)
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

    private var firstGoalOption: some View {
        NavigationLink(value: CoursesDestination.setGoal) {
            PlainCard(bgColor: Color.tintMint) {
                HStack(spacing: 12) {
                    OptionText(title: "Start with a goal",
                               message: "Set a target for your semester or courses and track it here.")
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
}

/// An option's bold title with a short explanation underneath.
struct OptionText: View {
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
struct OptionChevron: View {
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
