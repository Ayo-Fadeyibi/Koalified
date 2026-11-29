//
//  CoursesWidget.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 28/11/2026.
//

import WidgetKit
import SwiftUI

/// Cream fill with a 2pt black border drawn cleanly inside the widget's corner radius.
private struct CoursesWidgetBackground: View {
    var body: some View {
        ZStack {
            ContainerRelativeShape().fill(Color.widgetCream)
            ContainerRelativeShape().strokeBorder(Color.inkBorder, lineWidth: 2)
        }
    }
}

/// Neo-Brutalist pill badge matching the main app.
private struct CoursesPill<Content: View>: View {
    let fill: Color
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(fill)
            .clipShape(Capsule())
            .overlay(Capsule().stroke(Color.inkBorder, lineWidth: 1.5))
    }
}

/// A bordered card with the app's hard offset shadow.
private extension View {
    func inkCard(fill: Color, cornerRadius: CGFloat = 13) -> some View {
        self
            .background(fill)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
            .overlay(RoundedRectangle(cornerRadius: cornerRadius).stroke(Color.inkBorder, lineWidth: 2))
            .background(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(Color.inkBorder)
                    .offset(x: 2.5, y: 2.5)
            )
    }
}

struct CoursesWidgetView: View {
    let entry: CoursesEntry
    /// The size to draw, for the app's widget guide: `widgetFamily` can't be set outside a real widget.
    /// Nil inside a widget, which uses the size the person picked.
    let familyOverride: WidgetFamily?
    @Environment(\.widgetFamily) private var widgetFamily
    private var family: WidgetFamily { familyOverride ?? widgetFamily }

    init(entry: CoursesEntry, family: WidgetFamily? = nil) {
        self.entry = entry
        self.familyOverride = family
    }

    /// Tiles in the medium widget's 2 × 2 grid.
    private let maxTiles = 4
    /// Rows in the large widget.
    private let maxRows = 4

    var body: some View {
        if entry.courses.isEmpty {
            emptyStateView
        } else {
            switch family {
            case .systemSmall: smallView
            case .systemLarge: largeView
            default: mediumView
            }
        }
    }

    // MARK: - Small (count + colour dots)
    private var smallView: some View {
        VStack(alignment: .leading, spacing: 0) {
            CoursesPill(fill: Color.widgetMint) {
                Text("COURSES")
                    .font(fredoka(11, .bold))
                    .foregroundStyle(Color.textPrimary)
            }

            Spacer(minLength: 6)

            Text(entry.courses.count, format: .number)
                .font(fredoka(44, .bold))
                .foregroundStyle(Color.textPrimary)

            if let semesterLabel = entry.semesterLabel {
                Text(verbatim: semesterLabel)
                    .font(fredoka(12, .medium))
                    .foregroundStyle(Color.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }

            Spacer(minLength: 6)

            // One dot per course in its colour
            HStack(spacing: 5) {
                ForEach(Array(entry.courses.prefix(6).enumerated()), id: \.offset) { _, course in
                    Circle()
                        .fill(course.color.color)
                        .frame(width: 14, height: 14)
                        .overlay(Circle().stroke(Color.inkBorder, lineWidth: 1.5))
                }
            }
            .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(entry.courses.count) courses this semester"))
    }

    // MARK: - Medium (2 × 2 course tiles)
    private var mediumView: some View {
        let tiles = Array(entry.courses.prefix(maxTiles))

        return VStack(alignment: .leading, spacing: 8) {
            header

            Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                ForEach(Array(stride(from: 0, to: tiles.count, by: 2)), id: \.self) { start in
                    GridRow {
                        tile(tiles[start])
                        if start + 1 < tiles.count {
                            tile(tiles[start + 1])
                        } else {
                            // Keeps a lone last tile half width
                            Color.clear
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func tile(_ course: CourseSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: course.courseCode)
                .font(fredoka(15, .bold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(verbatim: averageText(course))
                .font(fredoka(11, .semibold))
                .opacity(0.85)
                .lineLimit(1)
        }
        .foregroundStyle(course.color.onColor)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .inkCard(fill: course.color.color, cornerRadius: 11)
        .accessibilityElement(children: .combine)
    }

    // MARK: - Large (rows with marked progress and the next assessment)
    private var largeView: some View {
        let rows = entry.courses.prefix(maxRows)
        let hiddenCount = entry.courses.count - rows.count

        return VStack(alignment: .leading, spacing: 10) {
            header

            ForEach(Array(rows.enumerated()), id: \.offset) { _, course in
                row(course)
            }

            Spacer(minLength: 0)

            if hiddenCount > 0 {
                Text(verbatim: "+\(hiddenCount) more")
                    .font(fredoka(12, .bold))
                    .foregroundStyle(Color.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func row(_ course: CourseSnapshot) -> some View {
        HStack(alignment: .center, spacing: 10) {
            // Course colour strip
            RoundedRectangle(cornerRadius: 3)
                .fill(course.color.color)
                .frame(width: 6)
                .overlay(RoundedRectangle(cornerRadius: 3).stroke(Color.inkBorder, lineWidth: 1))

            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline) {
                    Text(verbatim: course.courseCode)
                        .font(fredoka(15, .bold))
                        .foregroundStyle(Color.textPrimary)
                    Spacer(minLength: 4)
                    Text(verbatim: averageText(course))
                        .font(fredoka(12, .bold))
                        .foregroundStyle(Color.textPrimary)
                }

                markedBar(course)

                Text(verbatim: nextText(course))
                    .font(fredoka(11, .medium))
                    .foregroundStyle(Color.textSecondary)
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .inkCard(fill: Color.widgetRowWhite)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(course.courseCode), \(averageText(course)), \(markedText(course)), \(nextText(course))"))
    }

    /// How much of the grade has been marked, filled in the course colour.
    private func markedBar(_ course: CourseSnapshot) -> some View {
        Capsule()
            .fill(Color.inkBorder.opacity(0.12))
            .frame(height: 5)
            .overlay(alignment: .leading) {
                GeometryReader { proxy in
                    Capsule()
                        .fill(course.color.color)
                        .frame(width: proxy.size.width * min(max(course.markedWeight / 100, 0), 1))
                }
            }
    }

    // MARK: - Header ("COURSES" + "SEMESTER 2, 2026")
    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("COURSES")
                .font(fredoka(13, .bold))
                .foregroundStyle(Color.textSecondary)

            Spacer()

            if let semesterLabel = entry.semesterLabel {
                Text(verbatim: semesterLabel.uppercased())
                    .font(fredoka(12, .bold))
                    .foregroundStyle(Color.textSecondary)
                    .lineLimit(1)
            }
        }
    }

    // MARK: - Empty State
    private var emptyStateView: some View {
        VStack(alignment: .leading, spacing: 0) {
            CoursesPill(fill: Color.widgetMint) {
                Text("COURSES")
                    .font(fredoka(11, .bold))
                    .foregroundStyle(Color.textPrimary)
            }

            Spacer(minLength: 8)

            Text("No courses yet.")
                .font(fredoka(family == .systemSmall ? 18 : 24, .bold))
                .foregroundStyle(Color.textPrimary)

            Text("Add or import them in Koalified.")
                .font(fredoka(family == .systemSmall ? 12 : 14, .regular))
                .foregroundStyle(Color.textSecondary)
                .padding(.top, 2)

            Spacer(minLength: 4)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: - Helpers

    /// "Avg 78%", or "No marks yet".
    private func averageText(_ course: CourseSnapshot) -> String {
        guard let average = course.average else { return String(localized: "No marks yet") }
        return String(localized: "Avg \((average / 100).formatted(.percent.precision(.fractionLength(0))))")
    }

    /// "40% marked".
    private func markedText(_ course: CourseSnapshot) -> String {
        String(localized: "\((course.markedWeight / 100).formatted(.percent.precision(.fractionLength(0)))) marked")
    }

    /// "Next: Quiz 2 · Fri 4 Dec", or "Nothing due".
    private func nextText(_ course: CourseSnapshot) -> String {
        guard let title = course.nextTitle, let due = course.nextDueDate else { return String(localized: "Nothing due") }
        return String(localized: "Next: \(title) · \(due.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))")
    }
}

/// Home screen widget with the current semester's courses. The kind is kept from the earlier course-count
/// widget so widgets already on someone's home screen carry on working.
struct CoursesWidget: Widget {
    let kind = "KoalifiedWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: CoursesProvider()) { entry in
            CoursesWidgetView(entry: entry)
                .containerBackground(for: .widget) { CoursesWidgetBackground() }
        }
        .configurationDisplayName("Courses")
        .description("See this semester's courses, your average so far and what's due next.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

// MARK: - Preview
private let previewCourses = [
    CourseSnapshot(courseCode: "COMP3400", title: "Functional & Logic Programming", color: .teal,
                   earnedPoints: 32, markedWeight: 40, nextTitle: "Assignment 2", nextDueDate: .now.addingTimeInterval(86400 * 3)),
    CourseSnapshot(courseCode: "DECO1800", title: "Design Computing Studio I", color: .violet,
                   earnedPoints: 18, markedWeight: 25, nextTitle: "Design Report", nextDueDate: .now.addingTimeInterval(86400 * 9)),
    CourseSnapshot(courseCode: "MATH1051", title: "Calculus & Linear Algebra I", color: .amber,
                   earnedPoints: 0, markedWeight: 0, nextTitle: "Quiz 2", nextDueDate: .now.addingTimeInterval(86400 * 5)),
    CourseSnapshot(courseCode: "CSSE2310", title: "Computer Systems Principles", color: .yellow,
                   earnedPoints: 55, markedWeight: 60, nextTitle: nil, nextDueDate: nil),
    CourseSnapshot(courseCode: "STAT2003", title: "Probability & Statistics", color: .rose,
                   earnedPoints: 10, markedWeight: 15, nextTitle: "Final Exam", nextDueDate: .now.addingTimeInterval(86400 * 20))
]

#Preview(as: .systemSmall) {
    CoursesWidget()
} timeline: {
    CoursesEntry(date: .now, semesterLabel: "Semester 2, 2026", courses: previewCourses)
    CoursesEntry(date: .now, semesterLabel: nil, courses: [])
}

#Preview(as: .systemMedium) {
    CoursesWidget()
} timeline: {
    CoursesEntry(date: .now, semesterLabel: "Semester 2, 2026", courses: previewCourses)
    CoursesEntry(date: .now, semesterLabel: "Semester 2, 2026", courses: Array(previewCourses.prefix(3)))
}

#Preview(as: .systemLarge) {
    CoursesWidget()
} timeline: {
    CoursesEntry(date: .now, semesterLabel: "Semester 2, 2026", courses: previewCourses)
}
