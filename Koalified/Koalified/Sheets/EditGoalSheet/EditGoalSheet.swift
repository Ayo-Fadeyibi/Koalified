//
//  EditGoalSheet.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 2/12/2026.
//

import SwiftUI
import SwiftData

/// Changes the target of an existing goal: the GPA for a semester or degree goal, or each course's grade for course goals.
struct EditGoalSheet: View {
    let kind: GoalKind
    let onSaved: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var courses: [Course]
    @Query private var semesterGoals: [SemesterGoal]
    @Query private var degreeGoals: [DegreeGoal]

    @State private var selectedGPA = ""
    /// Target grade per course, keyed by course so the steppers can bind to it.
    @State private var grades: [PersistentIdentifier: Int] = [:]

    private var current: [Course] { courses.currentSemester }
    private var goalCourses: [Course] { current.filter { $0.goal != nil } }

    private let gpaChoices = DegreePlan.targetChoices

    var body: some View {
        VStack(alignment: .leading) {
            Text(title)
                .primaryTextStyling()
                .padding(.bottom, 20)

            PlainCard {
                if kind == .course {
                    courseTargets
                } else {
                    gpaTarget
                }
            }

            Spacer()

            PlainPrimaryButton(title: "Save") { save() }
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .onAppear(perform: prefill)
    }

    private var title: LocalizedStringKey {
        switch kind {
        case .semester: "Edit semester goal"
        case .course: "Edit course goals"
        case .degree: "Edit degree goal"
        }
    }

    // MARK: - Form

    private var gpaTarget: some View {
        VStack(alignment: .leading, spacing: 12) {
            CardHeading("TARGET GPA")
            NeoSegmentedPicker(options: gpaChoices.map(label), selection: $selectedGPA)
        }
    }

    private var courseTargets: some View {
        VStack(alignment: .leading, spacing: 12) {
            CardHeading("TARGET GRADES")
            ForEach(goalCourses) { course in
                HStack {
                    DegreeCourseRow(code: course.courseCode, detail: course.title ?? "") {}
                    TargetGradeStepper(grade: grade(for: course), range: 4...7)
                        .fixedSize()
                }
            }
        }
    }

    private func grade(for course: Course) -> Binding<Int> {
        Binding(
            get: { grades[course.persistentModelID] ?? 6 },
            set: { grades[course.persistentModelID] = $0 }
        )
    }

    // MARK: - Saving

    /// The picker shows formatted text, so match it back to the number instead of parsing it,
    /// which would fail in regions that write "6,0".
    private var pickedGPA: Double? {
        gpaChoices.first { label($0) == selectedGPA }
    }

    private func label(_ gpa: Double) -> String {
        gpa.formatted(.number.precision(.fractionLength(1)))
    }

    private func prefill() {
        switch kind {
        case .semester:
            selectedGPA = label(semesterGoals.goal(for: current)?.targetGPA ?? DegreePlan.defaultTargetGPA)
        case .degree:
            selectedGPA = label(degreeGoals.first?.targetGPA ?? DegreePlan.defaultTargetGPA)
        case .course:
            for course in goalCourses {
                grades[course.persistentModelID] = Int(course.goal?.targetGrade ?? 6)
            }
        }
    }

    private func save() {
        switch kind {
        case .semester:
            if let gpa = pickedGPA { semesterGoals.goal(for: current)?.targetGPA = gpa }
        case .degree:
            guard let gpa = pickedGPA else { break }
            if let goal = degreeGoals.first {
                goal.targetGPA = gpa
            } else {
                modelContext.insert(DegreeGoal(targetGPA: gpa))
            }
        case .course:
            for course in goalCourses {
                if let grade = grades[course.persistentModelID] {
                    course.goal?.targetGrade = Double(grade)
                }
            }
        }
        try? modelContext.save()
        onSaved()
        dismiss()
    }
}

#Preview {
    EditGoalSheet(kind: .semester) {}
        .modelContainer(PreviewData.container)
}
