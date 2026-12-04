//
//  DegreePlanScreen.swift
//  Koalified
//
//  The degree plan, opened from the header's report button: its own header, navigation stack and every screen pushed from it.
//

import SwiftUI
import SwiftData

struct DegreePlanScreen: View {
    @State private var path = NavigationPath()
    /// Shared by the report import screens (Import report → mySI-net → Report found → Review results).
    @State private var importReport = ImportReport()

    var body: some View {
        NavigationStack(path: $path) {
            VStack(alignment: .leading, spacing: 16) {
                DegreePlanHeader()
                DegreePlanView(path: $path)
            }
            .padding([.horizontal, .top], Layout.screenPadding)
            // Let the content run behind the tab bar instead of stopping above it.
            .ignoresSafeArea(edges: .bottom)
            .background(Color.screenBackground)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: CoursesDestination.self) { destination($0) }
        }
        .environment(importReport)
    }

    @ViewBuilder
    private func destination(_ destination: CoursesDestination) -> some View {
        switch destination {
        case .goals:
            DegreeGoalsView()
        case .importReport:
            ImportReportView(path: $path)
        case .mySINet:
            MySINetView(path: $path)
        case .reportFound:
            ReportFoundView(path: $path)
        case .reviewReport:
            ReviewResultsView(onSaved: { path.append(CoursesDestination.reportSaved) })
        case .reportSaved:
            // Tapping goes back to the first screen, which now shows the report.
            CelebrationView(title: "Results imported successfully") {
                path = NavigationPath()
            }
            .toolbar(.hidden, for: .navigationBar)
        case .gpaAnalytics:
            GPAAnalyticsView(path: $path)
        case .boostGPA:
            BoostGPAView(path: $path)
        case .setGoal:
            GoalView(path: $path)
        case .goalCreated(let kind):
            // Clears the goal form off the stack, so going back from the goal map lands on the goals list.
            CelebrationView(title: "Goal created successfully") {
                var next = NavigationPath()
                next.append(CoursesDestination.goals)
                next.append(CoursesDestination.goalContent(kind))
                path = next
            }
            .toolbar(.hidden, for: .navigationBar)
        case .goalContent(let kind):
            GoalContent(kind: kind, path: $path)
        case .semesterTracker:
            SemesterTrackerView(path: $path)
        case .whatIf:
            WhatIfPlannerView()
        case .roadmap:
            DegreeRoadmapView()
        }
    }
}

#Preview {
    DegreePlanScreen()
        .modelContainer(PreviewData.container)
}
