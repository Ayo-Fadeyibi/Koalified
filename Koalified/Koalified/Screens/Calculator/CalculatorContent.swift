//
//  CalculatorContent.swift
//  Koalified
//

import SwiftUI
import SwiftData

/// The Calculator tab when courses exist: pick a course, then switch between What if (try marks and see
/// the projected average) and Targets (the average needed on what's left for each grade, and the marks
/// already locked in).
struct CalculatorContent: View {
    private enum Mode: CaseIterable {
        case whatIf, targets

        var label: String {
            switch self {
            case .whatIf: String(localized: "What if")
            case .targets: String(localized: "Targets")
            }
        }
    }

    @Query private var courses: [Course]
    
    private var currentSemesterCourses: [Course] {
        courses.currentSemester
    }

    @State private var selectedGrade = 5
    @State private var mode = Mode.whatIf
    
    
    @State private var editingCourse: Course?

    @State private var selectedCourse: Course?
    @State private var hypotheticalMarks: [PersistentIdentifier: Double] = [:]

    private var displayedCourse: Course? {
        currentSemesterCourses.first(where: { $0 == selectedCourse }) ?? currentSemesterCourses.first
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: Layout.sectionSpacing) {
            coursePicker

            NeoSegmentedPicker(options: Mode.allCases.map(\.label),
                               selection: Binding(get: { mode.label },
                                                  set: { label in mode = Mode.allCases.first { $0.label == label } ?? mode }))

            if let course = displayedCourse {
                GradeCard(course: course, hypotheticalMarks: hypotheticalMarks, showsProjection: mode == .whatIf)
            }
            
            ScrollView {
                VStack(alignment: .leading, spacing: Layout.sectionSpacing) {
                    if let course = displayedCourse {
                        switch mode {
                        case .whatIf:
                            WhatIfCard(course: course, hypotheticalMarks: $hypotheticalMarks)
                        case .targets:
                            targets(for: course)
                        }
                    }
                        
                    Color.clear.frame(height: 100)
                }
            }
            .scrollIndicators(.hidden)
        }
        .ignoresSafeArea(edges: .bottom)
        .navigationDestination(item: $editingCourse) { CourseDetailView(course: $0) }
    }

    /// Each grade's needed average, the chosen target broken down per assessment, and the marks banked so far.
    @ViewBuilder
    private func targets(for course: Course) -> some View {
        PlainCard {
            TargetGradeCard(targetGrade: $selectedGrade)
        }

        RequiredMarkCard(course: course, targetGrade: selectedGrade)

        GradeBreakdown(course: course) { editingCourse = course }
    }

    /// Course dropdown (the shared `FloatingDropdown`), keyed by the stable course key.
    private var coursePicker: some View {
        
        VStack(alignment: .leading) {
        
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(currentSemesterCourses) { course in
                            PlainPillButton(
                                title: LocalizedStringKey(course.courseCode),
                                bgColor: course == displayedCourse ? Color.mintFill : Color.cardSurface
                            ) {
                                selectedCourse = course
                            }
                        }
                    }
                }
        }
        
    }
}

#Preview {
    NavigationStack {
        CalculatorContent()
            .padding(16)
    }
    .modelContainer(PreviewData.container)
}
