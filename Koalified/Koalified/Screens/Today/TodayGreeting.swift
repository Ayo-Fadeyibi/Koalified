//
//  TodayGreeting.swift
//  Koalified
//

import SwiftUI

/// "Good morning" with today's date, under the header on Today.
struct TodayGreeting: View {
    var body: some View {
        TimelineView(.everyMinute) { context in
            VStack(alignment: .leading, spacing: 2) {
                Text(greeting(at: context.date))
                    .font(.fredoka(.title, .bold))
                    .foregroundStyle(Color.textPrimary)
                Text(context.date, format: .dateTime.weekday(.wide).day().month(.wide))
                    .secondaryTextStyling()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
        }
    }

    private func greeting(at date: Date) -> LocalizedStringKey {
        switch Calendar.current.component(.hour, from: date) {
        case 5..<12: "Good morning"
        case 12..<17: "Good afternoon"
        case 17..<22: "Good evening"
        default: "Still up?"
        }
    }
}

#Preview {
    TodayGreeting()
        .padding()
        .background(Color.screenBackground)
}
