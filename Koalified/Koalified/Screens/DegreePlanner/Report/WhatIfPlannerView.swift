//
//  WhatIfPlannerView.swift
//  Koalified
//

import SwiftUI
import SwiftData

/// What if…: drag a final mark for each of this semester's courses and see the projected semester GPA.
struct WhatIfPlannerView: View {
    @Query private var courses: [Course]
    @Environment(\.modelContext) private var modelContext
    private let degree = DegreeSettings()
    private var targetGPA: Double { degree.targetGPA }

    /// The final mark being tried for each course, keyed by course code. Starts at the saved plan,
    /// or the average so far.
    @State private var finals: [String: Double] = [:]
    @State private var showSaved = false

    private var current: [Course] { courses.currentSemester }

    /// Average grade from the tried marks. Every course counts the same (UQ courses are usually 2 units).
    private var projectedGPA: Double? {
        guard !current.isEmpty else { return nil }
        let grades = current.map { uqGrade(forPercent: final(for: $0)) }
        return Double(grades.reduce(0, +)) / Double(grades.count)
    }

    var body: some View {
        DegreeScreen(title: "What if…") {
            Text("Drag to try a result in each course. Your projected GPA updates.")
                .secondaryTextStyling()
                .appearAnimation(order: 0)

            if current.isEmpty {
                DegreeInfoCard(title: "No courses this semester",
                               message: "Add your courses to try out results here.")
            }
            
            if let projectedGPA {
                projectedCard(projectedGPA).appearAnimation(order: current.count + 1)
            }

            ForEach(Array(current.enumerated()), id: \.element.id) { index, course in
                courseSlider(course).appearAnimation(order: index + 1)
            }

            
        } footer: {
            if !current.isEmpty {
                PlainPrimaryButton(title: "Save as my plan", action: savePlan)
            }
        }
        .onAppear {
            for course in current where finals[course.courseCode] == nil {
                finals[course.courseCode] = degree.plannedMarks[course.courseCode]
                    ?? (course.averageSoFar ?? 75).rounded()
            }
        }
        .PopUp(isPresented: $showSaved, message: "Plan saved", image: "circle-check", colour: Color.mintFill)
    }

    /// Saves this semester's tried marks to the degree plan, replacing any earlier ones for these courses.
    private func savePlan() {
        let plan = degree.plan
        for course in current {
            plan.plannedMarks[course.courseCode] = final(for: course)
        }
        try? modelContext.save()
        showSaved = true
    }

    private func final(for course: Course) -> Double {
        finals[course.courseCode] ?? course.averageSoFar ?? 75
    }

    // MARK: - Course slider

    private func courseSlider(_ course: Course) -> some View {
        let mark = final(for: course)
        let grade = uqGrade(forPercent: mark)

        return PlainCard {
            HStack(spacing: 8) {
                Text(course.courseCode)
                    .font(.fredoka(.callout, .semibold))
                    .foregroundStyle(Color.textPrimary)
                Spacer(minLength: 0)
                DegreeChip(title: "Grade \(grade)", bgColor: Color.gradeTint(grade))
            }

            // The tried mark, big enough to read while dragging.
            VStack(spacing: 0) {
                Text("\(Int(mark))%")
                    .font(.fredoka(.largeTitle, .bold))
                    .foregroundStyle(Color.textPrimary)
                    .monospacedDigit()
                Text("Final mark")
                    .font(.fredoka(.caption, .semibold))
                    .textCase(.uppercase)
                    .foregroundStyle(Color.textSecondary)
            }
            .centredInCard()
            .accessibilityHidden(true)

            Slider(value: Binding(get: { final(for: course) },
                                  set: { finals[course.courseCode] = $0 }),
                   in: 0...100, step: 1)
                .tint(Color.mintFill)
                .accessibilityLabel(Text("Final mark for \(course.courseCode)"))
                .accessibilityValue(Text("\(Int(mark)) percent, grade \(grade)"))
        }
        .sensoryFeedback(.selection, trigger: grade)
    }

    // MARK: - Projected

    private func projectedCard(_ gpa: Double) -> some View {
        let gap = gpa - targetGPA

        return PlainCard(bgColor: Color.tintMint) {
            HStack(alignment: .center) {
                DegreeSectionLabel("Projected semester GPA")
                Spacer(minLength: 8)
                if abs(gap) < 0.05 {
                    DegreeChip(title: "On target", bgColor: Color.cardSurface)
                } else if gap < 0 {
                    DegreeChip(title: "\(abs(gap).formatted(.number.precision(.fractionLength(1)))) below target",
                               bgColor: Color.tintAmber)
                } else {
                    DegreeChip(title: "\(gap.formatted(.number.precision(.fractionLength(1)))) above target",
                               bgColor: Color.cardSurface)
                }
            }

            Text(gpa, format: .number.precision(.fractionLength(1)))
                .font(.fredoka(.largeTitle, .bold))
                .foregroundStyle(Color.textPrimary)
                .contentTransition(.numericText(value: gpa))
                .animation(.snappy, value: gpa)
                .centredInCard()
        }
    }
}

#Preview {
    NavigationStack {
        WhatIfPlannerView()
    }
    .modelContainer(PreviewData.container)
}
