//
//  WeekAtAGlance.swift
//  Koalified
//
//  A number-first summary of the next seven days, shown on a free day so the screen isn't empty.
//

import SwiftUI
import SwiftData

struct WeekAtAGlance: View {
    @Query private var sessions: [ClassSession]
    @Query private var assessments: [AssessmentItem]

    private var weekEnd: Date { Calendar.current.date(byAdding: .day, value: 7, to: .now) ?? .now }

    private var weekSessions: [ClassSession] {
        sessions.filter { $0.start >= .now && $0.start < weekEnd }.sorted { $0.start < $1.start }
    }

    private var hoursInClass: Int {
        Int(weekSessions.reduce(0) { $0 + $1.end.timeIntervalSince($1.start) } / 3600)
    }

    private var dueSoon: [AssessmentItem] {
        assessments.filter { $0.dueDate >= .now && $0.dueDate < weekEnd && !$0.isDone }
            .sorted { $0.dueDate < $1.dueDate }
    }

    var body: some View {
        PlainCard {
            Text("NEXT 7 DAYS")
                .font(.fredoka(.caption, .bold))
                .foregroundStyle(Color.textSecondary)

            HStack(spacing: 10) {
                stat(weekSessions.count, "Classes", fill: Color.widgetMint)
                stat(hoursInClass, "Hours", fill: Color.widgetAmber)
                stat(dueSoon.count, "Due", fill: Color.tintLavender)
            }

            if let next = weekSessions.first {
                row(icon: "clock", text: Text("Next class \(next.start, format: .dateTime.weekday(.wide).hour().minute())"))
            }
            if let due = dueSoon.first {
                row(icon: "doc.text", text: Text("\(due.title) due \(due.dueDate, format: .dateTime.weekday(.wide))"))
            } else {
                row(icon: "checkmark.circle", text: Text("Nothing due this week"))
            }
        }
    }

    private func stat(_ value: Int, _ label: LocalizedStringKey, fill: Color) -> some View {
        VStack(spacing: 2) {
            Text(value, format: .number)
                .font(.fredoka(.title, .bold))
                .contentTransition(.numericText(value: Double(value)))
            Text(label)
                .font(.fredoka(.caption, .semibold))
                .opacity(0.75)
        }
        .foregroundStyle(Color.textPrimary)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(fill, in: RoundedRectangle(cornerRadius: Layout.radiusSmall))
        .accessibilityElement(children: .combine)
    }

    private func row(icon: String, text: Text) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .frame(width: 28, height: 28)
                .background(Color.tintMint, in: Circle())
                .accessibilityHidden(true)
            text.font(.fredoka(.subheadline, .medium))
            Spacer(minLength: 0)
        }
        .foregroundStyle(Color.textPrimary)
    }
}
