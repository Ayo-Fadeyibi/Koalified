//
//  TourOverlay.swift
//  Koalified
//

import SwiftUI

/// Dims the app and explains one tour step in a card. Header steps cut a hole around their button.
/// Touches are blocked underneath, so the only way on is Next, Back or Skip.
struct TourOverlay: View {
    @Binding var step: TourStep?
    let current: TourStep
    let targets: TourTargets
    let onFinish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AccessibilityFocusState private var isCardFocused: Bool

    private var spotlight: CGRect? { current.target.flatMap { targets.frames[$0] } }

    var body: some View {
        ZStack {
            dimming
            placedCard
        }
        .onAppear { isCardFocused = true }
        .onChange(of: current) { isCardFocused = true }
    }

    // MARK: - Dimming

    private var dimming: some View {
        GeometryReader { proxy in
            let origin = proxy.frame(in: .global).origin
            let hole = spotlight.map { $0.offsetBy(dx: -origin.x, dy: -origin.y).insetBy(dx: -6, dy: -6) }

            ZStack(alignment: .topLeading) {
                Path { path in
                    path.addRect(CGRect(origin: .zero, size: proxy.size))
                    if let hole { path.addEllipse(in: hole) }
                }
                // Lighter on the tab steps, where the screen itself is what's being shown.
                .fill(Color.black.opacity(hole == nil ? 0.3 : 0.6), style: FillStyle(eoFill: true))
                .contentShape(Rectangle())

                if let hole {
                    Circle()
                        .strokeBorder(Color.mintFill, lineWidth: 3)
                        .frame(width: hole.width, height: hole.height)
                        .offset(x: hole.minX, y: hole.minY)
                }
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    // MARK: - Card

    /// Under the spotlighted button, or just above the tab bar.
    private var placedCard: some View {
        GeometryReader { proxy in
            let top = spotlight.map { max($0.maxY - proxy.frame(in: .global).minY + 18, 0) }

            VStack(spacing: 0) {
                if let top {
                    Color.clear.frame(height: top)
                    card
                    Spacer(minLength: 0)
                } else {
                    Spacer(minLength: 0)
                    card.padding(.bottom, 72)
                }
            }
            .padding(.horizontal, Layout.screenPadding)
        }
    }

    private var card: some View {
        PlainCard {
            HStack(spacing: 12) {
                current.icon
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 20, height: 20)
                    .foregroundStyle(Color.textPrimary)
                    .frame(width: 40, height: 40)
                    .background(Color.tintMint, in: Circle())
                    .overlay(Circle().strokeBorder(Color.inkBorder, lineWidth: Layout.borderWidth))
                    .accessibilityHidden(true)

                Text(current.title)
                    .font(.fredoka(.title3, .bold))
                    .foregroundStyle(Color.textPrimary)

                Spacer(minLength: 0)

                Text("\(current.rawValue + 1) of \(TourStep.allCases.count)")
                    .font(.fredoka(.caption, .semibold))
                    .foregroundStyle(Color.textSecondary)
            }

            Text(current.message)
                .font(.fredoka(.subheadline))
                .foregroundStyle(Color.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            PlainPrimaryButton(title: current.next == nil ? "Done" : "Next") {
                if let next = current.next { go(to: next) } else { onFinish() }
            }

            HStack {
                if let previous = current.previous {
                    TextButton(title: "Back", font: .fredoka(.subheadline, .bold)) { go(to: previous) }
                }
                Spacer()
                if current.next != nil {
                    TextButton(title: "Skip tour", color: Color.textSecondary,
                               font: .fredoka(.subheadline, .bold), action: onFinish)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityFocused($isCardFocused)
    }

    private func go(to next: TourStep) {
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.3)) { step = next }
    }
}
