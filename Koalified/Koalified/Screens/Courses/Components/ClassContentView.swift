//
//  ClassContentView.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 24/11/2026.
//


import SwiftUI
import SwiftData

/// The classes card on the course detail screen: one row per weekly class (repeats collapsed),
/// with its type, day, time and room, and a button to add another.
struct ClassContentView: View {
    let course: Course

    /// One session per distinct weekly slot, in start order. Repeats across weeks are dropped.
    private var classes: [ClassSession] {
        var seen = Set<String>()
        return course.sessions
            .sorted { $0.start < $1.start }
            .filter { session in
                let weekday = Calendar.current.component(.weekday, from: session.start)
                let key = "\(session.type)-\(weekday)-\(minutesIntoDay(session.start))-\(minutesIntoDay(session.end))"
                return seen.insert(key).inserted
            }
    }

    /// Called when the user taps "Add a class".
    let onAdd: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isOpen: Bool

    /// - Parameter startsOpen: Whether the card begins expanded (handy for previews).
    init(course: Course, startsOpen: Bool = true, onAdd: @escaping () -> Void) {
        self.course = course
        self.onAdd = onAdd
        _isOpen = State(initialValue: startsOpen)
    }

    var body: some View {
        let classes = classes
        PlainCard {
            CardSectionHeader(
                title: "Classes",
                subtitle: classes.isEmpty ? nil : Text("^[\(classes.count) class](inflect: true) a week"),
                isExpanded: $isOpen
            )

            if isOpen {
                // No inner ScrollView: the course screen already scrolls, so the card just grows to fit.
                VStack(alignment: .leading, spacing: Layout.spaceL) {
                    if classes.isEmpty {
                        emptyState
                    } else {
                        VStack(spacing: 0) {
                            ForEach(classes) { session in
                                ClassRow(session: session, course: course)
                                // Hairline between rows, not after the last one.
                                if session.id != classes.last?.id {
                                    Divider()
                                }
                            }
                        }
                    }

                    PlainPrimaryButton(title: "Add a class") { onAdd() }
                }
                .transition(reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .top)))
            }
        }
        // Keeps the sliding content from drawing over the header or outside the card while it animates.
        .clipShape(RoundedRectangle(cornerRadius: Layout.radiusCard))
    }

    private var emptyState: some View {
        HStack(alignment: .top, spacing: Layout.spaceM) {
            Image(systemName: "calendar.badge.plus")
                .font(.title2)
                .foregroundStyle(Color.textSecondary)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("No classes yet.")
                    .font(.fredoka(.subheadline, .semibold))
                    .foregroundStyle(Color.textPrimary)
                Text("Import your timetable or add classes by hand.")
                    .font(.fredoka(.footnote))
                    .foregroundStyle(Color.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// One weekly class: a type badge in the course's colour, then the day and time, then the room.
private struct ClassRow: View {
    let session: ClassSession
    let course: Course

    @ScaledMetric(relativeTo: .subheadline) private var badgeWidth: CGFloat = 52

    private var timeRange: String {
        guard session.end > session.start else {
            return session.start.formatted(.dateTime.hour().minute())
        }
        return (session.start..<session.end).formatted(.interval.hour().minute())
    }

    var body: some View {
        HStack(alignment: .center, spacing: Layout.spaceM) {
            Text(verbatim: session.type.rawValue)
                .font(.fredoka(.subheadline, .bold))
                .foregroundStyle(course.color.onColor)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(width: badgeWidth)
                .padding(.vertical, Layout.spaceS)
                .background(course.color.color, in: RoundedRectangle(cornerRadius: Layout.radiusSmall))
                .overlay(
                    RoundedRectangle(cornerRadius: Layout.radiusSmall)
                        .strokeBorder(Color.inkBorder, lineWidth: 1.5)
                )

            VStack(alignment: .leading, spacing: 2) {
                Text("\(session.start, format: .dateTime.weekday(.abbreviated)) · \(timeRange)")
                    .font(.fredoka(.subheadline, .semibold))
                    .monospacedDigit()
                    .foregroundStyle(Color.textPrimary)

                if let location = session.locationText {
                    Text(location)
                        .font(.fredoka(.caption))
                        .foregroundStyle(Color.textSecondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.vertical, Layout.spaceS)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(Text(session.type.label)), \(session.start, format: .dateTime.weekday(.wide)) \(timeRange)\(session.locationText.map { ", \($0)" } ?? "")"))
    }
}

#Preview {
    let course = try! PreviewData.container.mainContext
        .fetch(FetchDescriptor<Course>(predicate: #Predicate { $0.courseCode == "CSSE1001" }))
        .first!

    ClassContentView(course: course, onAdd: {})
        .modelContainer(PreviewData.container)
        .mainContainerStyling()
}

#Preview("Empty") {
    // A course with no classes, in the empty container.
    let course = Course(courseCode: "COMP3506", title: "Algorithms & Data Structures",
                        term: .S2, year: 2026, color: .violet)
    EmptyPreviewData.container.mainContext.insert(course)

    return ClassContentView(course: course, startsOpen: true, onAdd: {})
        .modelContainer(EmptyPreviewData.container)
        .mainContainerStyling()
}
