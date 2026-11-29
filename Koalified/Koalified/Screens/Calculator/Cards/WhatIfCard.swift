//
//  WhatIfCard.swift
//  Koalified
//

import SwiftUI
import SwiftData

/// "What if" card: one slider per graded assessment to try out marks and watch the projected final
/// percentage and UQ grade change live. Slider values are kept here only; saved marks are never touched.
struct WhatIfCard: View {
    let course: Course

    /// Starting point for assessments that haven't been marked yet.
    private static let ungradedBaseline = 75.0

    /// Slider values the user has moved away from their baseline. Anything not in here shows its
    /// baseline, so edited or newly added marks are picked up without going stale.
    @State private var simulated: [PersistentIdentifier: Double] = [:]
    /// The assessment whose exact mark is being typed in.
    @State private var typingItem: AssessmentItem?
    @State private var typedMark = ""

    /// Weighted assessments, oldest due date first. Pass/fail work carries no weight, so it's left out.
    private var items: [AssessmentItem] {
        course.assessments.filter { !$0.isPassFail }.sorted { $0.dueDate < $1.dueDate }
    }

    /// The saved mark, or the default for work that hasn't been marked.
    private func baseline(for item: AssessmentItem) -> Double {
        item.mark.map { max(min($0, 100), 0) } ?? Self.ungradedBaseline
    }

    private func value(for item: AssessmentItem) -> Double {
        simulated[item.persistentModelID] ?? baseline(for: item)
    }

    /// Final course percentage if every assessment scores its slider value.
    private var projectedFinal: Double {
        items.reduce(0) { $0 + value(for: $1) * $1.weight / 100 }
    }

    /// Highest UQ grade whose cutoff the projected final reaches.
    private var projectedGrade: Int {
        uqGradeCutoffs.last { projectedFinal >= $0.cutoff }?.grade ?? 1
    }

    private func format(_ value: Double) -> String {
        // Halves round up (11.25 -> 11.3), matching how marks are usually rounded.
        value.formatted(.number.precision(.fractionLength(0...1)).rounded(rule: .toNearestOrAwayFromZero))
    }

    var body: some View {
        PlainCard {
            // The pill is overlaid so it doesn't grow the header; otherwise the sliders
            // would jump under the user's finger as soon as one moves.
            CardHeading("WHAT IF")
                .frame(maxWidth: .infinity, alignment: .leading)
                .overlay(alignment: .trailing) {
                    if !simulated.isEmpty {
                        Button {
                            withAnimation(.snappy) { simulated = [:] }
                        } label: {
                            PlainPill(title: "Reset", horizontalPadding: 12, verticalPadding: 4)
                        }
                        .buttonStyle(.plain)
                        .transition(.scale.combined(with: .opacity))
                    }
                }

            if items.isEmpty {
                Text("Add weighted assessments to try out marks")
                    .secondaryTextStyling()
            } else {
                headline

                ForEach(items) { item in
                    CardDivider()
                    sliderRow(for: item)
                }
            }
        }
        // A light tick whenever the projection crosses a passing grade boundary (50, 65, 75, 85).
        .sensoryFeedback(.selection, trigger: projectedGrade) { old, new in max(old, new) >= 4 }
        .alert(typingItem?.title ?? "", isPresented: Binding(
            get: { typingItem != nil },
            set: { if !$0 { typingItem = nil } }
        )) {
            TextField("Mark (%)", text: $typedMark)
                .keyboardType(.decimalPad)
            Button("Set") { applyTypedMark() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Enter a mark from 0 to 100")
        }
    }

    /// Projected final percentage and the UQ grade it lands on.
    private var headline: some View {
        HStack(alignment: .lastTextBaseline, spacing: 10) {
            Text(verbatim: "\(format(projectedFinal))%")
                .font(.fredoka(.largeTitle, .bold))
                .foregroundStyle(Color.accent)
                .contentTransition(.numericText(value: projectedFinal))
            Text("projected · grade \(projectedGrade)")
                .secondaryTextStyling()
                .contentTransition(.numericText(value: Double(projectedGrade)))
        }
        .animation(.snappy, value: projectedFinal)
    }

    private func sliderRow(for item: AssessmentItem) -> some View {
        let current = value(for: item)
        // How far this slider has moved the final percentage from the baseline.
        let delta = (current - baseline(for: item)) * item.weight / 100

        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(verbatim: item.title)
                    .font(.fredoka(.body))
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(1)
                PlainPill(title: "\(item.weightLabel) weight", horizontalPadding: 8, verticalPadding: 2)
                Spacer()
                // Tap to type an exact mark instead of scrubbing.
                Button {
                    typedMark = format(current)
                    typingItem = item
                } label: {
                    Text(verbatim: "\(format(current))%")
                        .font(.fredoka(.body, .bold))
                        .foregroundStyle(Color.textPrimary)
                        .underline()
                        .contentTransition(.numericText(value: current))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("Set an exact mark for \(item.title)"))
            }

            Slider(value: Binding(
                get: { current },
                set: { simulated[item.persistentModelID] = $0 }
            ), in: 0...100, step: 0.5)
            .tint(Color.accent)
            .accessibilityLabel(Text(verbatim: item.title))
            .accessibilityValue(Text(verbatim: "\(format(current))%"))

            HStack {
                Text(item.mark == nil ? "Not marked yet" : "Saved \(format(baseline(for: item)))%")
                Spacer()
                if abs(delta) >= 0.05 {
                    Text(verbatim: "\(delta > 0 ? "+" : "")\(format(delta))% to final")
                        .foregroundStyle(delta > 0 ? Color.accent : Color.errorText)
                }
            }
            .font(.fredoka(.footnote))
            .foregroundStyle(Color.textSecondary)
        }
    }

    /// Snaps the typed mark to the slider's 0.5 steps within 0–100; ignores anything that isn't a number.
    private func applyTypedMark() {
        guard let item = typingItem,
              let mark = Double(typedMark.replacingOccurrences(of: ",", with: ".")) else { return }
        let snapped = (max(min(mark, 100), 0) * 2).rounded() / 2
        withAnimation(.snappy) { simulated[item.persistentModelID] = snapped }
    }
}

/// Shows the card for the first sample course (CSSE1001, which has marked and unmarked work).
private struct WhatIfCardPreview: View {
    @Query(sort: \Course.courseCode) private var courses: [Course]

    var body: some View {
        ScrollView {
            if let course = courses.first {
                WhatIfCard(course: course)
                    .padding()
            }
        }
    }
}

#Preview {
    WhatIfCardPreview()
        .modelContainer(PreviewData.container)
}
