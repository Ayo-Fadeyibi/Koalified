//
//  NextClassCard.swift
//  Koalified
//

import SwiftUI
import SwiftData

/// The highlighted card at the top of the agenda: the next class, when it starts, where it is, and walking directions.
struct NextClassView: View {
    var sessions: [ClassSession]
    var onSeeWeek: () -> Void = {}
    let onViewAssessment: () -> Void

    @State private var refreshCount = 0
    @Environment(\.openURL) private var openURL

    var body: some View {
        TimelineView(.periodic(from: .distantPast, by: 1)) { context in
            let now = context.date
            let todaySessions = findTodaysSessions(from: sessions, now: now)
            let upcomingSessions = findUpcomingSessions(from: sessions, now: now)

            let nextSession = upcomingSessions.first
            let laterSessions = Array(upcomingSessions.dropFirst())
            let timeLeft = countdownLabel(to: nextSession, now: now)
            let isLive = nextSession.map { $0.start <= now } ?? false

            VStack(spacing: 18) {
                if nextSession == nil && todaySessions.isEmpty {
                    NoClassView(onSeeWeek: onSeeWeek, onViewAssessment: onViewAssessment, now: context.date)
                } else if nextSession == nil {
                    AllDoneToday(onSeeWeek: onSeeWeek)
                    upcomingList(laterSessions: [])
                } else if let nextSession {
                    heroCard(for: nextSession, timeLeft: timeLeft, isLive: isLive)
                    upcomingList(laterSessions: laterSessions)
                }
            }
        }
    }

    // MARK: - Hero Next Class Card

    @ViewBuilder
    private func heroCard(for session: ClassSession, timeLeft: String, isLive: Bool) -> some View {
        let accentColor = isLive ? Color.courseAmber : Color.greenDeep

        PlainCard {
            VStack(alignment: .leading, spacing: 16) {

                // 1. Header: Live status + session type eyebrow on left, course code pill on right
                HStack(alignment: .center, spacing: 8) {
                    HStack(spacing: 6) {
                        if isLive {
                            Circle()
                                .fill(Color.courseAmber)
                                .frame(width: 8, height: 8)
                        }

                        Text(isLive ? "IN PROGRESS · \(Text(session.type.label))" : session.type.label)
                            .textCase(.uppercase)
                            .font(.fredoka(.caption, .bold))
                            .tracking(0.6)
                            .foregroundStyle(accentColor)
                    }

                    Spacer()

                    if let code = session.course?.courseCode {
                        PlainPill(
                            title: LocalizedStringKey(code),
                            bgColor: isLive ? Color.courseAmber : Color.mintFill
                        )
                    }
                }

                // 2. Primary Focus: Building & Time Range + Room / Clash Badge
                HStack(alignment: .top, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        if let building = session.building, !building.isEmpty {
                            Text(building)
                                .font(.fredoka(.title3, .bold))
                                .foregroundStyle(Color.textPrimary)
                                .lineLimit(2)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Label {
                            Text(verbatim: timeRange(from: session))
                                .font(.fredoka(.subheadline, .medium))
                        } icon: {
                            Image(systemName: "clock")
                                .font(.caption.weight(.semibold))
                        }
                        .foregroundStyle(Color.textSecondary)
                    }

                    Spacer(minLength: 8)

                    roomOrClashBadge(for: session)
                }

                // 3. Split-Flap Countdown Board
                SplitFlapDisplay(text: timeLeft, replayTrigger: refreshCount, tileHeight: 48)
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                    .onTapGesture { refreshCount += 1 }
                    .sensoryFeedback(.impact(weight: .light), trigger: refreshCount)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(isLive ? "Ends in \(timeLeft)" : "Starts in \(timeLeft)")

                // 4. Walking Directions CTA
                if let building = session.building, !building.isEmpty,
                   let url = mapsWalkingURL(to: building) {
                    PlainPrimaryButton(title: "Walk there in Apple Maps") {
                        openURL(url)
                    }
                }
            }
            .padding(.vertical, 4)
        }
    }

    @ViewBuilder
    private func roomOrClashBadge(for session: ClassSession) -> some View {
        let isClash = session.clashable == true
        let text = isClash ? "CLASH" : (session.room ?? "")

        if !text.isEmpty {
            HStack(spacing: 4) {
                if isClash {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.caption2)
                }
                Text(verbatim: text)
                    .font(.fredoka(.subheadline, .bold))
            }
            .foregroundStyle(isClash ? Color.courseAmber : Color.textPrimary)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isClash ? Color.courseAmber.opacity(0.14) : Color.secondary.opacity(0.1))
            )
        }
    }

    // MARK: - Upcoming List

    private func upcomingList(laterSessions: [ClassSession]) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                if !laterSessions.isEmpty {
                    Text("UPCOMING TODAY")
                        .font(.fredoka(.caption, .bold))
                        .tracking(0.6)
                        .foregroundStyle(Color.textSecondary)
                        .padding(.horizontal, 4)

                    ForEach(laterSessions) { session in
                        TodayClassRow(event: session)
                    }
                }

                if laterSessions.count <= 2 {
                    UpcomingAssessments()
                        .padding(.top, laterSessions.isEmpty ? 0 : 12)
                }
            }
            .padding(.bottom, 140)
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.always)
        .refreshable {
            refreshCount += 1
            try? await Task.sleep(for: .milliseconds(600))
        }
    }
}

#Preview {
    let start = Date().addingTimeInterval(20 * 60)
    let sessions = [
        ClassSession(
            start: start,
            end: start.addingTimeInterval(60 * 60),
            type: .LEC,
            room: "50-201",
            building: "Hawken Engineering Building"
        ),
        ClassSession(
            start: start.addingTimeInterval(120 * 60),
            end: start.addingTimeInterval(180 * 60),
            type: .TUT,
            room: "11A-130",
            building: "ModWest"
        )
    ]
    return NextClassView(sessions: sessions, onViewAssessment: {})
        .padding()
        .modelContainer(PreviewData.container)
}
