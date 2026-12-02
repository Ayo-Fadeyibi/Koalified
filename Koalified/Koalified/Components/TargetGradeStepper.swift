//
//  TargetGradeStepper.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 2/12/2026.
//

import SwiftUI

/**
 Compact − / + control for picking a target grade, small enough to sit beside a `FloatingDropdown` on one row. Matches the dropdown's ink border and stretches to the row's height.
 */
struct TargetGradeStepper: View {
    @Binding var grade: Int
    var range: ClosedRange<Int> = 4...7

    var body: some View {
        HStack(spacing: 0) {
            stepButton(systemImage: "minus", isEnabled: grade > range.lowerBound) {
                grade -= 1
            }

            Text("\(grade)")
                .font(.fredoka(.body, .bold))
                .monospacedDigit()
                .foregroundStyle(Color.textPrimary)
                .frame(minWidth: 28)
                .padding(.vertical, 4)
                .background(Color.gradeTint(grade), in: RoundedRectangle(cornerRadius: 6))
                .contentTransition(.numericText())

            stepButton(systemImage: "plus", isEnabled: grade < range.upperBound) {
                grade += 1
            }
        }
        .padding(.horizontal, 2)
        .frame(maxHeight: .infinity)
        .background(Color.cardSurface, in: RoundedRectangle(cornerRadius: Layout.radiusSmall - 4))
        .overlay(
            RoundedRectangle(cornerRadius: Layout.radiusSmall - 4)
                .strokeBorder(Color.inkBorder, lineWidth: 2)
        )
        .sensoryFeedback(.impact(weight: .light), trigger: grade)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Target grade")
        .accessibilityValue("\(grade)")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: if grade < range.upperBound { grade += 1 }
            case .decrement: if grade > range.lowerBound { grade -= 1 }
            @unknown default: break
            }
        }
    }

    private func stepButton(systemImage: String, isEnabled: Bool, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.snappy(duration: 0.2)) { action() }
        } label: {
            Image(systemName: systemImage)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(isEnabled ? Color.textPrimary : Color.textSecondary.opacity(0.4))
                .frame(width: 32, height: Layout.minTapTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
    }
}

#Preview {
    @Previewable @State var grade = 6
    TargetGradeStepper(grade: $grade)
        .fixedSize()
        .padding()
        .background(Color.screenBackground)
}
