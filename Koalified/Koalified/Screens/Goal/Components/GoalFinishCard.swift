//
//  GoalFinishCard.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 2/12/2026.
//

import SwiftUI

/// The card at the end of the path, e.g. "SEMESTER GOAL 6.0 / 7.0".
struct GoalFinishCard: View {
    let label: LocalizedStringKey
    let value: String
    let suffix: LocalizedStringKey
    var detail: String? = nil

    var body: some View {
        Card(bgColor: .mintFill) {
            VStack(spacing: 6) {
                Label(label, systemImage: "flag.checkered")
                    .font(.fredoka(.caption, .semibold))
                    .textCase(.uppercase)
                    .kerning(0.5)
                    .foregroundStyle(Color.textPrimary)
                BigNumber(value: value, suffix: suffix)
                if let detail {
                    Text(detail)
                        .font(.fredoka(.subheadline))
                        .foregroundStyle(Color.textSecondary)
                }
            }
            .centredInCard()
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    GoalFinishCard(label: "Semester goal", value: "6.0", suffix: "/ 7.0",
                   detail: "Average so far 5.8 · 0.2 to go")
        .padding()
        .background(Color.screenBackground)
}
