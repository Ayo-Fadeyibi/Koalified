//
//  PressableStyle.swift
//  Koalified
//
//  Shared press feedback: the button shrinks slightly under the finger and springs back.
//

import SwiftUI

/// Scales to 0.97 while pressed. Fast on press (so it feels instant), slightly softer on release.
/// With Reduce Motion on, it dims instead of scaling.
struct PressableStyle: ButtonStyle {
    var scale: CGFloat = 0.97

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? scale : 1)
            .opacity(configuration.isPressed && reduceMotion ? 0.7 : 1)
            .animation(.easeOut(duration: configuration.isPressed ? 0.12 : 0.2), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == PressableStyle {
    /// Press feedback used by every custom button.
    static var pressable: PressableStyle { PressableStyle() }
    static func pressable(scale: CGFloat) -> PressableStyle { PressableStyle(scale: scale) }
}
