//
//  AssessmentList.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 26/11/2026.
//

import SwiftUI
import SwiftData

/// Today's upcoming assessments as one compact card: a date block in the course's colour, the title,
/// and how long is left. Rows open the course; "See all" opens the wallet.
struct UpcomingAssessments: View {

    // Animated so added, deleted or newly past assessments ease in and out
    @Query(sort: \AssessmentItem.dueDate, animation: .snappy) private var assessments: [AssessmentItem]

    private let limit = 4

    private var dueAssessments: [AssessmentItem] {
        assessments.filter { $0.isLive && !$0.isDone && !$0.hasResult && $0.dueDate >= .now }
    }

    var body: some View {
        // Hidden when nothing is still to come. No scroll view of its own: the Today screen scrolls it
        // together with the rest of the day's classes.
        if !dueAssessments.isEmpty {
            PlainCard {
                HStack {
                    Text("UPCOMING ASSESSMENTS")
                        .font(.fredoka(.caption, .bold))
                        .foregroundStyle(Color.textSecondary)
                    Spacer()
                    NavigationLink(value: HeaderDestination.wallet) {
                        HStack(spacing: 4) {
                            Text("See all")
                            Image(systemName: "chevron.right")
                        }
                        .font(.fredoka(.footnote, .bold))
                        .foregroundStyle(Color.textPrimary)
                        .frame(minHeight: Layout.minTapTarget)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.pressable)
                }
                // The tap area is taller than the text; don't let it pad out the card.
                .padding(.vertical, -10)

                ForEach(Array(dueAssessments.prefix(limit).enumerated()), id: \.element.id) { index, item in
                    if index > 0 { CardDivider() }
                    row(item)
                }
            }
        }
    }

    @ViewBuilder
    private func row(_ item: AssessmentItem) -> some View {
        if let course = item.course {
            NavigationLink(value: HeaderDestination.course(course)) {
                rowContent(item, course: course)
            }
            .buttonStyle(.pressable(scale: 0.98))
        } else {
            rowContent(item, course: nil)
        }
    }

    private func rowContent(_ item: AssessmentItem, course: Course?) -> some View {
        HStack(spacing: 12) {
            dateBlock(item.dueDate,
                      fill: course?.color.color ?? Color.tintMint,
                      ink: course?.color.onColor ?? Color.textPrimary)

            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: item.title)
                    .font(.fredoka(.body, .bold))
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(1)
                Text(verbatim: [course?.courseCode, item.weightLabel].compactMap { $0 }.joined(separator: " · "))
                    .secondaryTextStyling()
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            timeLeft(item.dueDate)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private func dateBlock(_ date: Date, fill: Color, ink: Color) -> some View {
        VStack(spacing: 0) {
            Text(date, format: .dateTime.day())
                .font(.fredoka(.title3, .bold))
            Text(date, format: .dateTime.month(.abbreviated))
                .font(.fredoka(.caption2, .bold))
                .textCase(.uppercase)
        }
        .foregroundStyle(ink)
        .frame(width: 48, height: 48)
        .background(fill, in: RoundedRectangle(cornerRadius: Layout.radiusSmall))
    }

    /// "Today", "Tomorrow" or "5 days": pink when it's nearly here, amber within a week.
    private func timeLeft(_ date: Date) -> some View {
        let days = daysUntil(date)
        let tint: Color = days <= 1 ? .tintPink : days <= 7 ? .tintAmber : .cardSurface

        return Group {
            switch days {
            case ..<1: Text("Today")
            case 1: Text("Tomorrow")
            default: Text("\(days) days")
            }
        }
        .font(.fredoka(.caption, .bold))
        .foregroundStyle(Color.textPrimary)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(tint, in: Capsule())
        .overlay(Capsule().strokeBorder(Color.inkBorder, lineWidth: 1.5))
        .fixedSize()
    }
}

#Preview {
    NavigationStack {
        ScrollView {
            UpcomingAssessments()
                .padding()
        }
        .background(Color.screenBackground)
    }
    .modelContainer(PreviewData.container)
}
