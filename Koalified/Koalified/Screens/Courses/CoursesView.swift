//
//  CoursesView.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 22/10/2026.
//


import SwiftUI
import SwiftData

enum CoursesDestination: Hashable {
    case assessmentWallet
    // Degree plan
    case importReport
    case mySINet
    case reportFound
    case reviewReport
    case reportSaved
    case gpaAnalytics
    case boostGPA
    case setGoal
    case goalCreated(GoalKind)
    case goalContent(GoalKind)
    case semesterTracker
    case whatIf
    case roadmap
}

struct CoursesView: View {
    @Query private var courses: [Course]
    @Environment(\.modelContext) private var modelContext
    
    @State private var showAddCourse = false
    @State private var showAdded = false
    
    @State private var showImport = false

    @State var path = NavigationPath()
    /// Shared by the report import screens (Import report → mySI-net → Report found → Review results).
    @State private var importReport = ImportReport()
    
    var body: some View{
        NavigationStack (path: $path){

                VStack(alignment: .leading, spacing: 16) {
                    CoursesHeader(showAddCourse: $showAddCourse)
                        .padding(.bottom, 10)
                    
                    if courses.isEmpty {
                        CoursesEmptyView(onAdd: {showAddCourse = true}, onImport: {showImport = true})
                    } else {
                        CoursesContent(path: $path)
                    }
                }
                .padding([.horizontal, .top], Layout.screenPadding)
                .padding(.bottom, courses.isEmpty ? Layout.screenPadding : 0)
                // With courses, let the list run behind the tab bar instead of stopping above it.
                .ignoresSafeArea(edges: courses.isEmpty ? [] : .bottom)
                .background(Color.screenBackground)
                .sheet(isPresented: $showAddCourse) { AddCourseSheet(onSaved: { showAdded = true }).sheetBorder() }
                .sensoryFeedback(.impact(weight: .medium), trigger: showImport) { _, isShown in isShown }
                .sheet(isPresented: $showImport) { ImportLinkSheet().sheetBorder() }
                .PopUp(isPresented: $showAdded, message: "Course added successfully", image: "circle-check", colour: Color.mintFill)
                .toolbar(.hidden, for: .navigationBar)
                .profileDestination()
                .navigationDestination(for: Course.self) { course in
                    CourseDetailView(course: course)
                        
                }
                .navigationDestination(for: CoursesDestination.self) { destination in
                    switch destination {
                    case .assessmentWallet:
                        WalletView()
                    case .importReport:
                        ImportReportView(path: $path)
                    case .mySINet:
                        MySINetView(path: $path)
                    case .reportFound:
                        ReportFoundView(path: $path)
                    case .reviewReport:
                        ReviewResultsView(onSaved: { path.append(CoursesDestination.reportSaved) })
                    case .reportSaved:
                        // Tapping goes back to Courses, where the Degree plan segment now shows the report.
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
                        // Clears the goal form off the stack too, so going back from the goal map lands on the degree plan.
                        CelebrationView(title: "Goal created successfully") {
                            path = NavigationPath()
                            path.append(CoursesDestination.goalContent(kind))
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
        .environment(importReport)
    }
    
}



#Preview("With courses") {
    CoursesView().modelContainer(PreviewData.container)
}

#Preview("Empty") {
    CoursesView().modelContainer(EmptyPreviewData.container)
}
