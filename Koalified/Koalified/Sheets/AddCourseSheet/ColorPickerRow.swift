//
//  ColorPickerRow.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 25/10/2026.
//

import SwiftUI

/// A row of colour swatches for choosing a course colour. A tick marks the current choice;
/// when nothing has been picked (`selection` is nil) the `fallback` colour is ticked.
struct ColorPickerRow: View {
    @Binding var selection: CourseColor?
    let fallback: CourseColor

    /// The colour to show as selected.
    private var current: CourseColor { selection ?? fallback }

    var body: some View {
        FormField("Colour") {
            // All the swatches are wider than a phone screen, so the row scrolls sideways.
            ScrollViewReader { proxy in
                ScrollView(.horizontal) {
                    HStack(spacing: 0) {
                        ForEach(CourseColor.selectable, id: \.self) { option in
                            Button {
                                withAnimation(.spring(duration: 0.3, bounce: 0.2)) { selection = option }
                            } label: {
                                Circle()
                                    .fill(option.color)
                                    .frame(width: 32, height: 32)
                                    .overlay {
                                        if option == current {
                                            Image(systemName: "checkmark")
                                                .font(.caption.weight(.bold))
                                                .foregroundStyle(option.onColor)
                                                .transition(.scale(scale: 0.5).combined(with: .opacity))
                                        }
                                    }
                                    // A ring around the chosen swatch, drawn in the ink colour.
                                    .padding(3)
                                    .overlay {
                                        Circle()
                                            .strokeBorder(Color.inkBorder, lineWidth: 2)
                                            .opacity(option == current ? 1 : 0)
                                    }
                                    // Keeps a comfortable tap area without spreading the swatches out.
                                    .frame(minWidth: Layout.minTapTarget, minHeight: Layout.minTapTarget)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.pressable(scale: 0.9))
                            .accessibilityAddTraits(option == current ? .isSelected : [])
                            .accessibilityLabel(option.rawValue.capitalized)
                            .id(option)
                        }
                    }
                }
                .scrollIndicators(.hidden)
                .sensoryFeedback(.selection, trigger: selection)
                // When editing a course whose colour is off-screen, bring its swatch into view.
                .onAppear { proxy.scrollTo(current) }
            }
        }
    }
}
