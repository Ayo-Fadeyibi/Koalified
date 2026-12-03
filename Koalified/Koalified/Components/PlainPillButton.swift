//
//  PlainPillButton.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 1/12/2026.
//

import SwiftUI

struct PlainPillButton: View {
    let title: LocalizedStringKey
    var systemImage: String? = nil
    var color: Color = Color.textPrimary
    var bgColor: Color = Color.cardSurface
    var horizontalPadding: CGFloat = 16
    var verticalPadding: CGFloat = 8
    var shadowOffset: CGFloat = 3
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Group {
                if let systemImage {
                    Label(title, systemImage: systemImage)
                } else {
                    Text(title)
                }
            }
            .font(.fredoka(.footnote, .semibold))
            .foregroundStyle(color)
            .padding(.horizontal, horizontalPadding)
                .padding(.vertical, verticalPadding)
                .background(bgColor, in: RoundedRectangle(cornerRadius: Layout.radiusLarge))
                .overlay(
                    RoundedRectangle(cornerRadius: Layout.radiusLarge)
                        .strokeBorder(Color.inkBorder, lineWidth: 2)
                )
        }
        .buttonStyle(.pressable)
    }
}

#Preview {
    PlainPillButton(title: "Current", bgColor: Color.tintMint) {}
}
