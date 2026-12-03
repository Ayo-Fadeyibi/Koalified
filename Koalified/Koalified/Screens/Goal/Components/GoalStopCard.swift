//
//  GoalStopCard.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 2/12/2026.
//

import SwiftUI

/// The card beside a node: title and chip, detail lines, and an optional progress bar.
struct GoalStopCard: View {
    let stop: GoalStop

    @State private var barShown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(stop.title)
                    .font(.fredoka(.headline, .bold))
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 4)
                DegreeChip(title: stop.chip, bgColor: stop.chipColour)
            }

            ForEach(stop.lines, id: \.self) { line in
                Text(line)
                    .font(.fredoka(.subheadline))
                    .foregroundStyle(Color.textSecondary)
            }

            if let progress = stop.progress {
                GeometryReader { proxy in
                    Capsule()
                        .fill(Color.textSecondary.opacity(0.15))
                        .overlay(alignment: .leading) {
                            Capsule()
                                .fill(Color.mintFill)
                                .frame(width: proxy.size.width * (barShown || reduceMotion ? min(max(progress, 0), 1) : 0))
                        }
                }
                .frame(height: 10)
                .onAppear {
                    guard !barShown else { return }
                    withAnimation(.easeOut(duration: 0.7).delay(0.3)) { barShown = true }
                }
            }
        }
        .padding(Layout.screenPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: Layout.radiusCard).fill(Color.cardSurface))
        .overlay {
            RoundedRectangle(cornerRadius: Layout.radiusCard)
                .strokeBorder(Color.inkBorder, lineWidth: Layout.borderWidth)
        }
    }
}

#Preview {
    GoalStopCard(stop: GoalStop(id: "COMP3506", title: "COMP3506",
                                chip: "On track", chipColour: .tintMint,
                                lines: ["Target 6 · need 72% on the rest", "4 of 5 marked"],
                                progress: 0.8, node: .text("6"), nodeColour: .tintMint))
        .padding()
        .background(Color.screenBackground)
}
