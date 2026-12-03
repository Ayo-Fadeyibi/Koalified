//
//  NumberPadDoneBar.swift
//  Koalified
//
//  Number and decimal pads have no return key. A field reports that it has focus with `numberPadFocus`,
//  and the screen or popup that holds it shows a "Done" bar above the keyboard with `numberPadDoneBar`.
//  Plain SwiftUI: a keyboard toolbar only shows inside a navigation stack, and UIKit input accessories
//  aren't reliable with SwiftUI text fields.
//

import SwiftUI
import UIKit

private struct NumberPadFocusKey: PreferenceKey {
    static let defaultValue = false
    static func reduce(value: inout Bool, nextValue: () -> Bool) { value = value || nextValue() }
}

extension View {
    /// Tells the enclosing `numberPadDoneBar` whether this number-pad field has focus.
    func numberPadFocus(_ isFocused: Bool) -> some View {
        preference(key: NumberPadFocusKey.self, value: isFocused)
    }

    /// Shows a "Done" bar above the keyboard while any `numberPadFocus` field inside has focus.
    /// Apply it to the view that fills the sheet or popup, so the bar sits just above the keyboard.
    func numberPadDoneBar() -> some View {
        modifier(NumberPadDoneBar())
    }
}

private struct NumberPadDoneBar: ViewModifier {
    @State private var isShown = false
    /// Top edge of the keyboard on screen; infinity while it's hidden.
    @State private var keyboardTop: CGFloat = .infinity
    /// Bottom edge of the view this is applied to, on screen.
    @State private var containerBottom: CGFloat = 0

    /// How far the view's bottom edge runs under the keyboard. Zero when the view already stops above it,
    /// so the bar sits right above the keyboard whether or not the container avoids it.
    private var overlap: CGFloat {
        keyboardTop.isFinite ? max(containerBottom - keyboardTop, 0) : 0
    }

    func body(content: Content) -> some View {
        content
            .onPreferenceChange(NumberPadFocusKey.self) { focused in
                withAnimation(.easeOut(duration: 0.2)) { isShown = focused }
            }
            .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY } action: { containerBottom = $0 }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { note in
                guard let frame = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
                let screenHeight = UIScreen.main.bounds.height
                withAnimation(.easeOut(duration: 0.25)) {
                    keyboardTop = frame.minY >= screenHeight ? .infinity : frame.minY
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if isShown {
                    Button {
                        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                    } label: {
                        Text("Done")
                            .font(.fredoka(.body, .bold))
                            .foregroundStyle(Color.onMint)
                            .padding(.horizontal, 20)
                            .frame(minHeight: Layout.minTapTarget)
                            .background(Color.mintFill, in: Capsule())
                            .overlay(Capsule().strokeBorder(Color.inkBorder, lineWidth: Layout.borderWidth))
                    }
                    .buttonStyle(.pressable)
                    .padding(.trailing, Layout.screenPadding)
                    .padding(.bottom, 8)
                    .offset(y: -overlap)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
    }
}
