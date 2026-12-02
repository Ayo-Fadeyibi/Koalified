//
//  RingStack.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 2/12/2026.
//

import SwiftUI

/// Concentric progress rings, outermost first, each filled clockwise from the top, with `centre` in the middle.
/// Rings get thinner as there are more of them so the middle keeps room. Used for marks and GPA breakdowns.
struct RingStack<ID: Hashable, Centre: View>: View {
    struct Ring: Identifiable {
        let id: ID
        /// 0...1
        let fraction: Double
        let colour: Color
    }

    let rings: [Ring]
    var size: CGFloat = 190
    @ViewBuilder let centre: Centre

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    var body: some View {
        let lineWidth = max(6, min(14, 60 / CGFloat(max(rings.count, 1)) - 4))
        let gap: CGFloat = 4

        ZStack {
            ForEach(Array(rings.enumerated()), id: \.element.id) { index, ring in
                ZStack {
                    Circle()
                        .stroke(Color.textSecondary.opacity(0.15), lineWidth: lineWidth)
                    Circle()
                        .trim(from: 0, to: appeared ? min(max(ring.fraction, 0), 1) : 0)
                        .stroke(ring.colour, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                }
                .padding(CGFloat(index) * (lineWidth + gap) + lineWidth / 2)
            }

            centre
        }
        .frame(width: size, height: size)
        .onAppear {
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.8)) { appeared = true }
        }
    }
}

#Preview {
    RingStack(rings: [
        .init(id: 1, fraction: 0.85, colour: CourseColor.blue.color),
        .init(id: 2, fraction: 0.7, colour: CourseColor.green.color),
        .init(id: 3, fraction: 0.6, colour: CourseColor.orange.color),
    ]) {
        Text("6.0")
            .font(.fredoka(.largeTitle, .bold))
    }
    .padding()
}
