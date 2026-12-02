//
//  CalculatorContent.swift
//  Koalified
//

import SwiftUI
import SwiftData

/// The Calculator tab when courses exist: pick a course, choose a target grade, see the average needed on
/// what's left, and review the marks already locked in.
struct CalculatorContent: View {
    @Query private var courses: [Course]
    
    private var currentSemesterCourses: [Course] {
        courses.currentSemester
    }

    @State private var selectedGrade = 5
    
    
    @State private var editingCourse: Course?

    @State private var selectedCourse: Course?
    @State private var hypotheticalMarks: [PersistentIdentifier: Double] = [:]

    private var displayedCourse: Course? {
        currentSemesterCourses.first(where: { $0 == selectedCourse }) ?? currentSemesterCourses.first
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: Layout.sectionSpacing) {
            coursePicker

            if let course = displayedCourse {
                GradeCard(course: course, hypotheticalMarks: hypotheticalMarks, showsProjection: true)
            }
            
            ScrollView {
                VStack(alignment: .leading, spacing: Layout.sectionSpacing) {
                   
                    //GradeBreakdown(course: displayedCourse)
                    if let course = displayedCourse {
                        WhatIfCard(course: course, hypotheticalMarks: $hypotheticalMarks)
                    }
                        
                    Color.clear.frame(height: 100)
                }
            }
            .scrollIndicators(.hidden)
        }
        .ignoresSafeArea(edges: .bottom)
        .navigationDestination(item: $editingCourse) { CourseDetailView(course: $0) }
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
