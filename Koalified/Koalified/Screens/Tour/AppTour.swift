//
//  AppTour.swift
//  Koalified
//
//  The guided tour shown after onboarding (and again from Settings): its steps, and where the
//  header buttons it points at are on screen.
//

import SwiftUI

/// A header button the tour can spotlight.
enum TourTarget: Hashable {
    case degreePlan, wallet, add, profile
}

enum TourStep: Int, CaseIterable {
    case today, timetable, courses, calculator, degreePlan, wallet, add, profile

    var next: TourStep? { TourStep(rawValue: rawValue + 1) }
    var previous: TourStep? { TourStep(rawValue: rawValue - 1) }

    /// The tab shown behind this step. The header steps are explained on Today.
    var tab: AppTab {
        switch self {
        case .timetable: .timetable
        case .courses: .courses
        case .calculator: .calculator
        default: .today
        }
    }

    /// The button to spotlight; nil for the steps about a whole tab.
    var target: TourTarget? {
        switch self {
        case .degreePlan: .degreePlan
        case .wallet: .wallet
        case .add: .add
        case .profile: .profile
        default: nil
        }
    }

    var icon: Image {
        switch self {
        case .today: Image("house")
        case .timetable: Image("calendar-range")
        case .courses: Image("book-open")
        case .calculator: Image("calculator")
        case .degreePlan: Image("file-chart-column")
        case .wallet: Image("credit-card")
        case .add: Image(systemName: "plus")
        case .profile: Image("user")
        }
    }

    var title: LocalizedStringKey {
        switch self {
        case .today: "Today"
        case .timetable: "Timetable"
        case .courses: "Courses"
        case .calculator: "Calculator"
        case .degreePlan: "Degree plan"
        case .wallet: "Assessment wallet"
        case .add: "Add something"
        case .profile: "Settings"
        }
    }

    var message: LocalizedStringKey {
        switch self {
        case .today: "Your next class with a countdown and walking directions, what's due soon and key semester dates."
        case .timetable: "Your classes by week or by day. Tap a class to see its details."
        case .courses: "Every course with its classes, assessments and marks. Pick a year and semester, then open one."
        case .calculator: "See your grade so far and what you need on the rest to reach your target."
        case .degreePlan: "GPA analytics from your studies report, goals, what-if grades and a roadmap of your degree."
        case .wallet: "Every assessment as a ticket. Tear off the stub when it's done."
        case .add: "Import your timetable, or add a class or deadline yourself."
        case .profile: "Change your language, reminders and app lock, add widgets, or take this tour again."
        }
    }
}

/// Where each spotlight target is, in global coordinates. Reported by Today's header.
@Observable
final class TourTargets {
    var frames: [TourTarget: CGRect] = [:]
}

extension EnvironmentValues {
    /// True on the one header whose buttons the tour points at.
    @Entry var reportsTourTargets = false
}

private struct TourTargetReporter: ViewModifier {
    let target: TourTarget
    @Environment(TourTargets.self) private var targets: TourTargets?
    @Environment(\.reportsTourTargets) private var isReporting

    func body(content: Content) -> some View {
        content.onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
            if isReporting { targets?.frames[target] = frame }
        }
    }
}

extension View {
    func tourTarget(_ target: TourTarget) -> some View {
        modifier(TourTargetReporter(target: target))
    }
}
