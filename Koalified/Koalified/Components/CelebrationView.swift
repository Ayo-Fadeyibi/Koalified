//
//  CelebrationView.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 2/12/2026.
//

import SwiftUI

/// Full-screen celebration: a colour ripples up from the bottom edge to fill the screen, then a message appears.
/// Tapping anywhere once the message shows calls `onContinue`.
struct CelebrationView: View {
    let title: LocalizedStringKey
    var message: LocalizedStringKey = "Tap anywhere to continue"
    var colour: Color = .greenDeep
    var onContinue: () -> Void = {}

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var waveFilled = false
    @State private var screenFilled = false
    @State private var showText = false

    var body: some View {
        GeometryReader { proxy in
            // Big enough for a circle centred on the bottom edge to reach the top corners.
            let diameter = 2 * hypot(proxy.size.width / 2, proxy.size.height)

            ZStack {
                Color.screenBackground

                if reduceMotion {
                    colour
                        .opacity(screenFilled ? 1 : 0)
                } else {
                    // A lighter circle leads so the fill has a soft wave edge.
                    ripple(diameter: diameter, in: proxy.size, filled: waveFilled)
                        .opacity(0.35)
                    ripple(diameter: diameter, in: proxy.size, filled: screenFilled)
                }

                VStack(spacing: 12) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 34, weight: .bold))
                        .frame(width: 80, height: 80)
                        .background(Circle().fill(.white.opacity(0.2)))
                        .overlay(Circle().strokeBorder(.white, lineWidth: Layout.borderWidth))
                        .symbolEffect(.bounce, value: showText)
                        .scaleEffect(showText || reduceMotion ? 1 : 0.9)
                        .padding(.bottom, 8)
                        .accessibilityHidden(true)
                    Text(title)
                        .font(.fredoka(.title2, .bold))
                        .multilineTextAlignment(.center)
                    Text(message)
                        .font(.fredoka(.subheadline, .medium))
                        .opacity(0.8)
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 32)
                .opacity(showText ? 1 : 0)
                .offset(y: showText || reduceMotion ? 0 : 12)
            }
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .onTapGesture { if showText { onContinue() } }
        .sensoryFeedback(.success, trigger: screenFilled) { _, filled in filled }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { onContinue() }
        .navigationBarBackButtonHidden()
        .task { await play() }
    }

    private func ripple(diameter: CGFloat, in size: CGSize, filled: Bool) -> some View {
        Circle()
            .fill(colour)
            .frame(width: diameter, height: diameter)
            .scaleEffect(filled ? 1 : 0.001)
            .position(x: size.width / 2, y: size.height)
    }

    private func play() async {
        if reduceMotion {
            withAnimation(.easeInOut(duration: 0.4)) { screenFilled = true }
            withAnimation(.easeOut(duration: 0.3).delay(0.3)) { showText = true }
            return
        }

        withAnimation(.easeOut(duration: 0.8)) { waveFilled = true }
        try? await Task.sleep(for: .seconds(0.15))
        withAnimation(.easeOut(duration: 0.8)) { screenFilled = true }
        withAnimation(.spring(duration: 0.4).delay(0.6)) { showText = true }
    }
}

#Preview {
    CelebrationView(title: "Goal created successfully")
}
