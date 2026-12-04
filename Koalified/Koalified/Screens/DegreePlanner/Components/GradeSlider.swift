//
//  GradeSlider.swift
//  Koalified
//
//  A 1–7 grade slider. Drawn by hand rather than using `Slider`, whose built-in haptics buzz
//  repeatedly when the thumb is held against an end. This one ticks once each time the grade changes.
//

import SwiftUI

struct GradeSlider: View {
    @Binding var grade: Int
    let label: LocalizedStringKey
    var range: ClosedRange<Int> = 1...7

    private let thumb: CGFloat = 30

    var body: some View {
        GeometryReader { proxy in
            let travel = max(proxy.size.width - thumb, 1)
            let x = travel * CGFloat(grade - range.lowerBound) / CGFloat(range.upperBound - range.lowerBound)

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.textSecondary.opacity(0.18))
                    .frame(height: 10)
                Capsule()
                    .fill(Color.mintFill)
                    .frame(width: x + thumb / 2, height: 10)
                Circle()
                    .fill(Color.cardSurface)
                    .overlay(Circle().strokeBorder(Color.inkBorder, lineWidth: Layout.borderWidth))
                    .frame(width: thumb, height: thumb)
                    .offset(x: x)
            }
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
            .onTapGesture { location in
                set(position: (location.x - thumb / 2) / travel, stickiness: 0.5)
            }
            .gesture(
                // Only sideways drags move the thumb, so a vertical swipe still scrolls the screen.
                DragGesture(minimumDistance: 8)
                    .onChanged { value in
                        guard abs(value.translation.width) > abs(value.translation.height) else { return }
                        // Needs to move a bit past halfway, so a finger resting between two grades doesn't flicker.
                        set(position: (value.location.x - thumb / 2) / travel, stickiness: 0.6)
                    }
            )
        }
        .frame(height: Layout.minTapTarget)
        .animation(.snappy(duration: 0.15), value: grade)
        .sensoryFeedback(.selection, trigger: grade)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(label))
        .accessibilityValue(Text(verbatim: "\(grade)"))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: if grade < range.upperBound { grade += 1 }
            case .decrement: if grade > range.lowerBound { grade -= 1 }
            @unknown default: break
            }
        }
    }

    /// Moves to the grade at `position` (0...1 along the track) once it's far enough from the current one.
    private func set(position: CGFloat, stickiness: CGFloat) {
        let exact = CGFloat(range.lowerBound) + position * CGFloat(range.upperBound - range.lowerBound)
        guard abs(exact - CGFloat(grade)) > stickiness else { return }
        let next = min(max(Int(exact.rounded()), range.lowerBound), range.upperBound)
        if next != grade { grade = next }
    }
}

#Preview {
    @Previewable @State var grade = 5
    GradeSlider(grade: $grade, label: "Grade")
        .padding()
        .background(Color.screenBackground)
}
