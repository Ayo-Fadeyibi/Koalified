//
//  RootView.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 22/10/2026.
//

import SwiftUI

enum AppTab: Hashable {
    case today, timetable, courses, calculator
}

/// Top-level view. Shows the main tab bar once onboarding is complete, otherwise the onboarding flow,
/// and applies the user's chosen language to the whole app.
struct RootView: View {
    /// Bumped to rebuild the tabs from their first screens.
    static let tabsResetKey = "tabsReset"
    /// True from when the tour is asked for until it's finished or skipped.
    static let tourPendingKey = "tourPending"

    @AppStorage("hasOnboarded") private var hasOnboarded = false
    @AppStorage("language") private var languageCode = "en"
    
    @AppStorage(RootView.tabsResetKey) private var tabsReset = 0
    @AppStorage(RootView.tourPendingKey) private var tourPending = false

    @State private var selectedTab: AppTab = .today
    @State private var tourStep: TourStep?
    @State private var tourTargets = TourTargets()
    
    var body: some View{
        Group{
            if hasOnboarded {
                TabView(selection: $selectedTab) {
                    
                    Tab("Today", image: "house", value: AppTab.today) {
                        TodayView(selectedTab: $selectedTab)
                    }
                    
                    Tab("Timetable", image: "calendar-range", value: AppTab.timetable) {
                        CalendarView()
                    }
                    
                    Tab ("Courses", image: "book-open", value: AppTab.courses) {
                        CoursesView()
                    }
                    
                    Tab ("Calculator", image: "calculator", value: AppTab.calculator) {
                        CalculatorView()
                    }
                    
                }
                .tint(Color.accent)
                .id(tabsReset)
                .environment(tourTargets)
                .accessibilityHidden(tourStep != nil)
                .overlay {
                    if let step = tourStep {
                        TourOverlay(step: $tourStep, current: step, targets: tourTargets, onFinish: endTour)
                            .transition(.opacity)
                    }
                }
                .onChange(of: tourStep) { _, step in
                    if let step { selectedTab = step.tab }
                }
                // The system tab bar sits above the overlay, so hold the tab while the tour is up.
                .onChange(of: selectedTab) { _, tab in
                    if let step = tourStep, tab != step.tab { selectedTab = step.tab }
                }
                .task(id: tourPending) { await startTourIfPending() }
            } else {
                OnboardingFlow()
            }
            
        }
        // Default font for any text that doesn't set its own.
        .font(.fredoka(.body))
        .environment(\.locale, Locale(identifier: languageCode))
    }

    /// Goes back to Today's first screen, waits for it to settle, then shows the first step.
    private func startTourIfPending() async {
        guard tourPending else { return }
        tourStep = nil
        selectedTab = .today
        tabsReset += 1
        try? await Task.sleep(for: .seconds(0.8))
        guard !Task.isCancelled else { return }
        withAnimation(.easeOut(duration: 0.25)) { tourStep = .today }
    }

    private func endTour() {
        withAnimation(.easeOut(duration: 0.25)) { tourStep = nil }
        selectedTab = .today
        tourPending = false
    }
}
