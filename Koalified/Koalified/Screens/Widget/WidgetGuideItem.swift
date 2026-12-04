//
//  WidgetGuideItem.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 28/11/2026.
//

import SwiftUI
import WidgetKit

/// One widget Koalified offers, as shown in the widget guide: its name, what it's for, the sizes it
/// comes in and a live preview drawn with the widget's own view and sample data.
enum WidgetGuideItem: CaseIterable, Identifiable {
    case courses, assessments, nextClass, todaySchedule, importantDates

    var id: Self { self }

    /// Matches the widget's name in the Home Screen widget gallery.
    var name: LocalizedStringKey {
        switch self {
        case .courses: "Courses"
        case .assessments: "Upcoming Assessments"
        case .nextClass: "Next class"
        case .todaySchedule: "Today's schedule"
        case .importantDates: "Important dates"
        }
    }

    /// Matches the widget's description in the gallery.
    var summary: LocalizedStringKey {
        switch self {
        case .courses: "See this semester's courses, your average so far and what's due next."
        case .assessments: "See your next assessment's course, title and a live countdown to its due date."
        case .nextClass: "Your next class, where it is and when it starts."
        case .todaySchedule: "Your classes for today, with what's on now and what's next."
        case .importantDates: "Countdowns to census, breaks and other semester milestones."
        }
    }

    /// Icon from Icons.xcassets.
    var icon: String {
        switch self {
        case .courses: "folder-closed"
        case .assessments: "wallet-cards"
        case .nextClass: "map-pin"
        case .todaySchedule: "calendar-range"
        case .importantDates: "sparkles"
        }
    }

    /// The sizes in the widget's `supportedFamilies`, smallest first.
    var families: [WidgetFamily] {
        switch self {
        case .courses: [.systemSmall, .systemMedium, .systemLarge]
        case .assessments: [.systemSmall, .systemMedium, .systemLarge]
        case .nextClass: [.systemSmall, .systemMedium]
        case .todaySchedule: [.systemMedium, .systemLarge]
        case .importantDates: [.systemSmall, .systemMedium]
        }
    }

    /// What each size shows, keyed by size.
    func details(for family: WidgetFamily) -> [LocalizedStringKey] {
        switch (self, family) {
        case (.courses, .systemSmall):
            ["How many courses you're taking this semester", "A dot in each course's colour"]
        case (.courses, .systemMedium):
            ["Up to four courses in their colours", "Your average mark in each so far"]
        case (.courses, .systemLarge):
            ["Your average in each course", "How much of each course has been marked", "The next assessment due in each course"]
        case (.assessments, .systemSmall):
            ["Your next assessment, its course and weight"]
        case (.assessments, .systemMedium):
            ["Your next assessment, its course and weight", "A live countdown that turns amber in the last 24 hours"]
        case (.assessments, .systemLarge):
            ["Your next assessment with a live countdown", "The three after it, with their weights"]
        case (.nextClass, _):
            ["Your next class and what type it is", "The room and building", "A countdown to when it starts, or what's on now"]
        case (.todaySchedule, _):
            ["Every class on today with its time and room", "Which classes are done, on now and next"]
        case (.importantDates, .systemSmall):
            ["The next semester milestone and how many days until it"]
        case (.importantDates, _):
            ["The next three milestones, such as census date and breaks", "How many days until each one"]
        default:
            []
        }
    }

    /// The widget's own view with the same sample data as the widget gallery.
    @ViewBuilder
    func preview(_ family: WidgetFamily) -> some View {
        switch self {
        case .courses:
            CoursesWidgetView(entry: CoursesProvider().sampleEntry, family: family)
        case .assessments:
            AssessmentWidgetView(entry: AssessmentProvider().sampleEntry, family: family)
        case .nextClass:
            NextClassWidgetView(entry: NextClassProvider().sampleEntry, family: family)
        case .todaySchedule:
            TodayScheduleWidgetView(entry: TodayScheduleProvider().sampleEntry, family: family)
        case .importantDates:
            ImportantDatesWidgetView(entry: ImportantDatesProvider().sampleEntry, family: family)
        }
    }
}

extension WidgetFamily {
    /// "Small", "Medium" or "Large", for the size picker.
    var guideLabel: String {
        switch self {
        case .systemSmall: String(localized: "Small")
        case .systemMedium: String(localized: "Medium")
        case .systemLarge: String(localized: "Large")
        default: String(localized: "Extra large")
        }
    }

    /// The widget's size in points on a 6.1-inch iPhone, so previews keep the real proportions.
    var guideSize: CGSize {
        switch self {
        case .systemSmall: CGSize(width: 170, height: 170)
        case .systemMedium: CGSize(width: 364, height: 170)
        default: CGSize(width: 364, height: 382)
        }
    }
}
