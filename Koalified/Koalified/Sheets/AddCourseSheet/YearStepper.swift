//
//  YearStepper.swift
//  Koalified
//

import SwiftUI

/// − year + control, drawn like the semester dropdown beside it.
struct YearStepper: View {
    @Binding var year: Int
    var range: ClosedRange<Int> = 2020...2035

    var body: some View {
        HStack(spacing: 0) {
            stepButton(systemImage: "minus", isEnabled: year > range.lowerBound) { year -= 1 }

            Text(verbatim: String(year))
                .font(.fredoka(.subheadline, .bold))
                .monospacedDigit()
                .foregroundStyle(Color.textPrimary)
                .contentTransition(.numericText(value: Double(year)))
                .frame(maxWidth: .infinity)

            stepButton(systemImage: "plus", isEnabled: year < range.upperBound) { year += 1 }
        }
        .padding(.horizontal, 4)
        .frame(height: 52)
        .background(Color.cardSurface, in: RoundedRectangle(cornerRadius: Layout.radiusSmall - 4))
        .overlay(
            RoundedRectangle(cornerRadius: Layout.radiusSmall - 4)
                .strokeBorder(Color.inkBorder, lineWidth: Layout.borderWidth)
        )
        .sensoryFeedback(.selection, trigger: year)
        // VoiceOver treats it as one control: swipe up or down to change the year.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Year"))
        .accessibilityValue(Text(verbatim: String(year)))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: if year < range.upperBound { year += 1 }
            case .decrement: if year > range.lowerBound { year -= 1 }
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
                .frame(width: Layout.minTapTarget, height: Layout.minTapTarget)
                .background(Color.tintMint.opacity(isEnabled ? 1 : 0.4), in: RoundedRectangle(cornerRadius: 6))
                .contentShape(Rectangle())
        }
        .buttonStyle(.pressable(scale: 0.92))
        .disabled(!isEnabled)
    }
}

#Preview {
    @Previewable @State var year = 2026
    YearStepper(year: $year)
        .padding()
        .background(Color.screenBackground)
}
