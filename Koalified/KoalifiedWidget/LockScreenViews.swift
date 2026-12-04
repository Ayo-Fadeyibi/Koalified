//
//  LockScreenViews.swift
//  Koalified
//
//  Lock Screen (accessory) layouts. The system draws these in one tint, so they rely on size and
//  weight rather than colour.
//

import WidgetKit
import SwiftUI

extension WidgetFamily {
    var isLockScreen: Bool {
        self == .accessoryCircular || self == .accessoryRectangular || self == .accessoryInline
    }
}

/// The widget's usual background on the Home Screen; nothing on the Lock Screen.
struct HomeScreenOnly<Background: View>: View {
    @ViewBuilder let background: Background
    @Environment(\.widgetFamily) private var family

    var body: some View {
        if family.isLockScreen { Color.clear } else { background }
    }
}

/// "3d" style circle: a big value over a short caption.
private struct CircularValue: View {
    let value: String
    let caption: String

    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: -1) {
                Text(verbatim: value)
                    .font(fredoka(18, .bold))
                    .minimumScaleFactor(0.5)
                Text(verbatim: caption)
                    .font(fredoka(10, .semibold))
                    .minimumScaleFactor(0.6)
            }
            .lineLimit(1)
            .padding(4)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct CircularIcon: View {
    let systemName: String

    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            Image(systemName: systemName)
                .font(.title2.weight(.semibold))
        }
    }
}

private struct RectangularLines: View {
    let title: String
    let line: String
    var detail: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(verbatim: title)
                .font(fredoka(15, .bold))
                .widgetAccentable()
            Text(verbatim: line)
                .font(fredoka(13, .medium))
            if !detail.isEmpty {
                Text(verbatim: detail)
                    .font(fredoka(12, .regular))
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        // The system's translucent backing, so the text stays readable over busy or black-and-white wallpapers.
        .background {
            AccessoryWidgetBackground()
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .accessibilityElement(children: .combine)
    }
}

struct NextClassLockScreenView: View {
    let entry: NextClassEntry
    let family: WidgetFamily

    var body: some View {
        if let next = entry.next {
            let isLive = next.start <= entry.date
            let time = next.start.formatted(date: .omitted, time: .shortened)
            let when = isLive ? String(localized: "NOW") : dayPrefix(for: next.start, from: entry.date) + time

            switch family {
            case .accessoryCircular:
                CircularValue(value: isLive ? String(localized: "NOW") : time, caption: next.courseCode)
            case .accessoryInline:
                Text(verbatim: [when, next.courseCode, next.room].compactMap { $0 }.joined(separator: " · "))
            default:
                RectangularLines(title: "\(next.courseCode) · \(next.typeLabel)",
                                 line: [when, next.room].compactMap { $0 }.joined(separator: " · "),
                                 detail: next.building ?? "")
            }
        } else {
            let message = entry.hasTimetable ? String(localized: "Nothing coming up") : String(localized: "No timetable yet")
            switch family {
            case .accessoryCircular: CircularIcon(systemName: entry.hasTimetable ? "checkmark" : "calendar.badge.plus")
            case .accessoryInline: Text(verbatim: message)
            default: RectangularLines(title: "Koalified", line: message)
            }
        }
    }
}

struct AssessmentLockScreenView: View {
    let entry: AssessmentEntry
    let family: WidgetFamily

    var body: some View {
        if let next = entry.next {
            let days = daysUntil(next.dueDate, from: entry.date)
            let left = daysLabel(max(days, 0))
            let weight = next.isPassFail
                ? String(localized: "Pass/fail")
                : "\(next.weight.formatted(.number.precision(.fractionLength(0...1))))%"

            switch family {
            case .accessoryCircular:
                CircularValue(value: "\(max(days, 0))d", caption: next.courseCode)
            case .accessoryInline:
                Text(verbatim: "\(next.title) · \(left)")
            default:
                RectangularLines(title: next.title,
                                 line: "\(next.courseCode) · \(weight)",
                                 detail: "\(left) · \(next.dueDate.formatted(.dateTime.weekday(.abbreviated).hour().minute()))")
            }
        } else {
            switch family {
            case .accessoryCircular: CircularIcon(systemName: "checkmark")
            case .accessoryInline: Text("Nothing due")
            default: RectangularLines(title: "Koalified", line: String(localized: "Nothing due"))
            }
        }
    }
}

struct ImportantDatesLockScreenView: View {
    let entry: ImportantDatesEntry
    let family: WidgetFamily

    var body: some View {
        if let next = entry.milestones.first {
            let days = daysUntil(next.date, from: entry.date)
            switch family {
            case .accessoryCircular:
                CircularValue(value: "\(days)d", caption: next.title)
            case .accessoryInline:
                Text(verbatim: "\(next.title) · \(daysLabel(days))")
            default:
                RectangularLines(title: next.title,
                                 line: daysLabel(days),
                                 detail: next.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))
            }
        } else {
            switch family {
            case .accessoryCircular: CircularIcon(systemName: "checkmark")
            case .accessoryInline: Text("All wrapped!")
            default: RectangularLines(title: "UQ", line: String(localized: "All wrapped!"))
            }
        }
    }
}

/// "" for today, otherwise "Tomorrow " or "Mon " to go in front of a time.
func dayPrefix(for date: Date, from now: Date) -> String {
    let label = dayName(for: date, from: now)
    return label.isEmpty ? "" : label + " "
}

/// "" for today, "Tomorrow", or the short weekday (with the date once it's a week or more away).
func dayName(for date: Date, from now: Date) -> String {
    switch daysUntil(date, from: now) {
    case ..<1: ""
    case 1: String(localized: "Tomorrow")
    case 2..<7: date.formatted(.dateTime.weekday(.abbreviated))
    default: date.formatted(.dateTime.day().month(.abbreviated))
    }
}
