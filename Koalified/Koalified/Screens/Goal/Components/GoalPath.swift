//
//  GoalPath.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 2/12/2026.
//

import SwiftUI

/// Lays the stops out in a zigzag, nodes alternating sides, and joins them with curved lines down to `finish`.
struct GoalPath<Finish: View>: View {
    let stops: [GoalStop]
    @ViewBuilder let finish: Finish

    private let nodeSize: CGFloat = 60

    /// Flips on first appearance so the connecting lines draw in after the stops arrive.
    @State private var linesDrawn = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 28) {
            ForEach(Array(stops.enumerated()), id: \.element.id) { index, stop in
                row(stop, index: index)
                    .appearAnimation(order: index)
            }

            finish
                .frame(maxWidth: 300)
                .anchorPreference(key: NodeAnchors.self, value: .bounds) { [stops.count: $0] }
                .padding(.top, 8)
                .appearAnimation(order: stops.count)
        }
        .onAppear {
            guard !linesDrawn else { return }
            linesDrawn = true
        }
        .backgroundPreferenceValue(NodeAnchors.self) { anchors in
            GeometryReader { proxy in
                connectors(anchors.mapValues { proxy[$0] })
            }
        }
    }

    private func row(_ stop: GoalStop, index: Int) -> some View {
        let nodeOnLeft = index.isMultiple(of: 2)
        let node = GoalNode(node: stop.node, colour: stop.nodeColour, size: nodeSize)
            .anchorPreference(key: NodeAnchors.self, value: .bounds) { [index: $0] }

        return HStack(spacing: 12) {
            if nodeOnLeft { node }
            GoalStopCard(stop: stop)
            if !nodeOnLeft { node }
        }
        .accessibilityElement(children: .combine)
    }

    /// Curves from the bottom of each node to the top of the next, ending at the top of the finish card.
    private func connectors(_ frames: [Int: CGRect]) -> some View {
        ZStack {
            ForEach(0..<stops.count, id: \.self) { index in
                if let from = frames[index], let to = frames[index + 1] {
                    let start = CGPoint(x: from.midX, y: from.maxY)
                    let end = CGPoint(x: to.midX, y: to.minY)
                    Path { path in
                        path.move(to: start)
                        path.addCurve(to: end,
                                      control1: CGPoint(x: start.x, y: start.y + 40),
                                      control2: CGPoint(x: end.x, y: end.y - 40))
                    }
                    .trim(from: 0, to: linesDrawn || reduceMotion ? 1 : 0)
                    .stroke(Color.inkBorder,
                            style: StrokeStyle(lineWidth: 3, lineCap: .round,
                                               dash: stops[index].isDone ? [] : [10, 8]))
                    .animation(.easeOut(duration: 0.5).delay(0.15 + Double(index) * 0.08), value: linesDrawn)
                }
            }
        }
    }
}

/// Collects the frame of each node (and the finish card, at index `stops.count`) so the connectors can be drawn behind them.
private struct NodeAnchors: PreferenceKey {
    static let defaultValue: [Int: Anchor<CGRect>] = [:]
    static func reduce(value: inout [Int: Anchor<CGRect>], nextValue: () -> [Int: Anchor<CGRect>]) {
        value.merge(nextValue()) { $1 }
    }
}
