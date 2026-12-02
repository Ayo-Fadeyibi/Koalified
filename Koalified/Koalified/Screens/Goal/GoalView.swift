//
//  Goal.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 2/12/2026.
//

import SwiftUI
import SwiftData

struct GoalView: View {
    
    @Environment(\.modelContext) private var modelContext

    @Query private var courses: [Course]
    @Query private var courseGoal: [CourseGoal]
    @Query private var semesterGoal: [SemesterGoal]
    
    private var currentSemesterGoal: SemesterGoal? {
        semesterGoal.first
    }
    
    let targetGPA = [
        5, 5.5, 6, 6.5, 7
    ]
    
    @State private var targetGrade = 7
    @State private var selectedGPA = "7.0"
    @State private var goalType = "Semester"
    
    struct GoalRow: Identifiable {
        let id = UUID()
        var course: Course?
        var target: Int = 6
    }

    @State private var rows = [GoalRow()]
    
    private var currentSemesterCourses: [Course] { courses.currentSemester }
    
    private let goalTypes = ["Semester", "Course"]

    // Course goals need at least one row with a course picked before there's anything to track.
    private var canStartTracking: Bool {
        goalType != "Course" || rows.contains { $0.course != nil }
    }
    
    @Binding var path: NavigationPath
    
    var body: some View {
        DegreeScreen(title: "Set your goal") {
            Text("Pick the courses or semester you want to track and the grade you're aiming for.")
                .secondaryTextStyling()
                .appearAnimation(order: 0)

            NeoSegmentedPicker(options: goalTypes, selection: $goalType)
                .appearAnimation(order: 1)

            Group {
                if goalType == "Semester" {
                    goalCard
                } else {
                    courseGoalCards
                }
            }
            .appearAnimation(order: 2)
            // Draws the card above the button so an open course dropdown floats over it instead of under it.
            .zIndex(1)

            PlainPrimaryButton(title: "Start tracking") {
                if goalType == "Course" { saveCourseGoals() } else {
                    saveSemesterGoal()
                }
                path.append(CoursesDestination.goalCreated(goalType == "Course" ? .course : .semester))
            }
            .disabled(!canStartTracking)
            .opacity(canStartTracking ? 1 : 0.5)
            // Coming back to add a second goal: start on the kind that hasn't been set.
            .onAppear {
                if semesterGoal.goal(for: currentSemesterCourses) != nil,
                   !currentSemesterCourses.contains(where: { $0.goal != nil }) {
                    goalType = "Course"
                }
            }

        }
    }
    

    // MARK: - Goal card

    private var goalCard: some View {
        PlainCard {
            VStack(alignment: .leading, spacing: 16) {
                coursesSection
                CardDivider()
                targetSection
            }
        }
    }

    // MARK: - Courses

    private var coursesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                CardHeading("CURRENT SEMESTER COURSES")
            }

            if currentSemesterCourses.isEmpty {
                Text("No courses added yet.")
                    .font(.fredoka(.subheadline))
                    .foregroundStyle(Color.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 12)
            } else {
                VStack(spacing: 10) {
                    ForEach(currentSemesterCourses) { course in
                        DegreeCourseRow(code: course.courseCode, detail: course.title ?? "") {}
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .plainStyling()
                    }
                }
            }
        }
    }

    // MARK: - Target

    private var targetSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            CardHeading("TARGET GPA")
            NeoSegmentedPicker(
                options: targetGPA.map { $0.formatted(.number.precision(.fractionLength(1))) },
                selection: $selectedGPA
            )
        }
    }

    // MARK: - Course goals

    // One card listing each course on a single row: pick the course, then the grade to aim for in it.
    private var courseGoalCards: some View {
        PlainCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    CardHeading("COURSES")
                    Spacer(minLength: 0)
                    PlainPillButton(title: "Add course", systemImage: "plus", horizontalPadding: 12, verticalPadding: 6) {
                        if rows.count < currentSemesterCourses.count {
                            rows.append(GoalRow())
                        }
                    }
                }
                
                ForEach($rows) { $row in
                    HStack {
                        FloatingDropdown(
                            options: [nil] + availableCourses(for: row).map(Optional.some),
                            selection: $row.course
                        ) { course in
                            course?.courseCode ?? "Choose"
                        }
                        TargetGradeStepper(grade: $row.target, range: 4...7)
                            .fixedSize(horizontal: true, vertical: false)
                        Button { rows.removeAll { $0.id == row.id } } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(Color.textSecondary)
                        }
                    }
                    // Earlier rows sit above later ones so an open dropdown menu floats over the rows below it.
                    .zIndex(Double(rows.count - (rows.firstIndex { $0.id == row.id } ?? 0)))
                }
            }
        }
    }

    // Courses not already picked by another row, so a course can only get one goal.
    private func availableCourses(for row: GoalRow) -> [Course] {
        let taken = rows.filter { $0.id != row.id }.compactMap { $0.course?.persistentModelID }
        return currentSemesterCourses.filter { !taken.contains($0.persistentModelID) }
    }

    // Replaces each picked course's goal. The old goal is deleted first so it isn't left in the store without a course.
    private func saveCourseGoals() {
        for row in rows {
            guard let course = row.course else { continue }
            if let old = course.goal { modelContext.delete(old) }
            course.goal = CourseGoal(targetGrade: Double(row.target))
        }
    }
    
    private func saveSemesterGoal() {
        guard let course = currentSemesterCourses.first,
              let gpa = Double(selectedGPA) else { return }

        if let existing = semesterGoal.first(where: { $0.term == course.term && $0.year == course.year }) {
            existing.targetGPA = gpa
        } else {
            modelContext.insert(SemesterGoal(term: course.term, year: course.year, targetGPA: gpa))
        }
    }

}

#Preview {
    GoalView(path: .constant(NavigationPath()))
}
