//
//  DegreePlanView.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 28/11/2026.
//

import SwiftUI

/// Degree plan start, shown in the Courses tab's "Degree plan" segment: pick between importing a UQ
/// studies report or starting with a goal GPA. Once a report is saved, `DegreePlanSummaryView` shows instead.
struct DegreePlanView: View {

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Track your GPA across your whole degree. Pick the option that fits where you are.")
                        .secondaryTextStyling()
                        .appearAnimation(order: 0)

                    importOption.appearAnimation(order: 1)
                    goalOption.appearAnimation(order: 2)
                }
            }
            .scrollIndicators(.hidden)

            privacyCard
                .appearAnimation(order: 3)
                // Courses runs behind the tab bar, so lift the card clear of the tab icons.
                .padding(.bottom, 110)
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
        .buttonStyle(.plain)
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
        .buttonStyle(.plain)
    }

    // MARK: - Privacy

    private var privacyCard: some View {
        DegreeInfoCard(title: "Private by design",
                       message: "Your report is read on this phone and never uploaded. No account needed.")
    }
}

/// An option's bold title with a short explanation underneath.
private struct OptionText: View {
    let title: LocalizedStringKey
    let message: LocalizedStringKey

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.fredoka(.title3, .bold))
                .foregroundStyle(Color.textPrimary)

            Text(message)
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
        DegreePlanView()
    }
}
