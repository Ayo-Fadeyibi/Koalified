//
//  GoalNode.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 2/12/2026.
//

import SwiftUI

/// The circle on the path: a tick or a number.
struct GoalNode: View {
    let node: GoalStop.Node
    let colour: Color
    let size: CGFloat

    var body: some View {
        Group {
            switch node {
            case .check:
                Image(systemName: "checkmark")
                    .font(.system(size: size * 0.4, weight: .bold))
            case .text(let text):
                Text(text)
                    .font(.fredoka(.title, .bold))
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .padding(6)
            }
        }
        .foregroundStyle(Color.textPrimary)
        .frame(width: size, height: size)
        .background {
            Circle()
                .fill(Color.inkShadow)
                .offset(x: Layout.shadowOffset, y: Layout.shadowOffset)
            Circle()
                .fill(colour)
                .overlay(Circle().strokeBorder(Color.inkBorder, lineWidth: Layout.borderWidth))
        }
        .accessibilityHidden(true)
    }
}

#Preview {
    HStack(spacing: 16) {
        GoalNode(node: .check, colour: .mintFill, size: 60)
        GoalNode(node: .text("6"), colour: .tintMint, size: 60)
        GoalNode(node: .text("7"), colour: .tintAmber, size: 60)
    }
    .padding()
    .background(Color.screenBackground)
}
