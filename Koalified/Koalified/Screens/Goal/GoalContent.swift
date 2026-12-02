//
//  GoalContent.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 2/12/2026.
//

import SwiftUI
import SwiftData

/// A winding path of stops leading to the goal: one stop per course (semester and course goals)
/// or per semester (degree goal), with a card for the goal itself at the end.
struct GoalContent: View {
    let kind: GoalKind
    @Binding var path: NavigationPath

    @Environment(\.modelContext) private var modelContext
    @Query private var courses: [Course]
    @Query private var semesterGoals: [SemesterGoal]
    @Query private var degreeGoals: [DegreeGoal]
    @Query(sort: \Report.importedAt, order: .reverse) private var reports: [Report]
    private let degree = DegreeSettings()

    @State private var showEdit = false
    @State private var showDeleteConfirm = false
    @State private var showUpdated = false

    private var current: [Course] { courses.currentSemester }
    private var currentGoal: SemesterGoal? { semesterGoals.goal(for: current) }

    var body: some View {
        DegreeScreen(title: title) {
            GoalPath(stops: stops) {
                finishCard
            }
            .appearAnimation(order: 0)
        }
        .toolbar {
            GoalToolbar(onDelete: { showDeleteConfirm = true }, onEdit: { showEdit = true })
        }
        .confirmationDialog(deleteTitle, isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("Delete", role: .destructive) { deleteGoal() }
            Button("Cancel", role: .cancel) { }
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: showEdit) { _, isShown in isShown }
        .sheet(isPresented: $showEdit) {
            EditGoalSheet(kind: kind) { showUpdated = true }
                .sheetBorder()
                .presentationDetents([.height(450)])
        }
        .PopUp(isPresented: $showUpdated, message: "Goal updated", image: "circle-check", colour: Color.mintFill, feedback: .success)
    }

    private var title: LocalizedStringKey {
        switch kind {
        case .semester: "Your semester goal"
        case .course: "Your course goals"
        case .degree: "Your degree goal"
        }
    }

    private var deleteTitle: LocalizedStringKey {
        switch kind {
        case .semester: "Delete your semester goal?"
        case .course: "Delete your course goals?"
        case .degree: "Delete your degree goal?"
        }
    }

    /// Removes the goal this map tracks, then goes back to the degree plan.
    private func deleteGoal() {
        switch kind {
        case .semester:
            if let currentGoal { modelContext.delete(currentGoal) }
        case .course:
            for course in current {
                if let goal = course.goal { modelContext.delete(goal) }
            }
        case .degree:
            degreeGoals.forEach(modelContext.delete)
        }
        try? modelContext.save()
        path = NavigationPath()
    }

    // MARK: - Stops

    private var stops: [GoalStop] {
        switch kind {
        case .semester:
            // Each course needs the grade the semester target rounds up to.
            let target = Int((currentGoal?.targetGPA ?? degree.targetGPA).rounded(.up))
            return current.map { GoalStop.course($0, target: target) }
        case .course:
            return current.compactMap { course in
                course.goal.map { GoalStop.course(course, target: Int($0.targetGrade)) }
            }
        case .degree:
            // Finished semesters from the latest report, then the one in progress.
            let done = (reports.first?.semesters.completed ?? []).map { GoalStop.semester($0, target: degreeTarget) }
            return done + [GoalStop.currentSemester(current, target: degreeTarget)].compactMap { $0 }
        }
    }

    // MARK: - Finish

    private var degreeTarget: Double { degreeGoals.first?.targetGPA ?? degree.targetGPA }

    @ViewBuilder
    private var finishCard: some View {
        switch kind {
        case .semester:
            GoalFinishCard(label: "Semester goal",
                           value: currentGoal.map { oneDecimal($0.targetGPA) } ?? "–",
                           suffix: "/ 7.0",
                           detail: goalProgressLine(current: current.liveGPA, target: currentGoal?.targetGPA,
                                                    prefix: String(localized: "Average so far")))
        case .course:
            let goals = current.filter { $0.goal != nil }
            GoalFinishCard(label: "Course goals",
                           value: "\(goals.filter(\.isOnTrackForGoal).count)",
                           suffix: "/ \(goals.count) on track")
        case .degree:
            GoalFinishCard(label: "Degree goal",
                           value: oneDecimal(degreeTarget),
                           suffix: "/ 7.0",
                           detail: goalProgressLine(current: reports.first?.cgpa, target: degreeTarget,
                                                    prefix: String(localized: "GPA so far")))
        }
    }

    private func oneDecimal(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(1)))
    }
}

#Preview("Semester") {
    NavigationStack {
        GoalContent(kind: .semester, path: .constant(NavigationPath()))
    }
    .modelContainer(PreviewData.container)
}

#Preview("Degree") {
    NavigationStack {
        GoalContent(kind: .degree, path: .constant(NavigationPath()))
    }
    .modelContainer(PreviewData.container)
}

#Preview("Course goals") {
    let container = PreviewData.container
    // The sample courses have no goals, so give them targets to show the coloured stops.
    let courses = (try? container.mainContext.fetch(FetchDescriptor<Course>())) ?? []
    for (course, target) in zip(courses, [6.0, 7.0]) where course.goal == nil {
        course.goal = CourseGoal(targetGrade: target)
    }
    return NavigationStack {
        GoalContent(kind: .course, path: .constant(NavigationPath()))
    }
    .modelContainer(container)
}
