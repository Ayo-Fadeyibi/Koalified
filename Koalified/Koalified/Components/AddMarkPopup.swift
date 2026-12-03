//
//  AddMarkPopup.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 24/11/2026.
//

import SwiftUI
import SwiftData

/**
 A centred pop-up card over a dimmed backdrop that lets the user enter the percentage mark for one assessment, or pick Pass or Fail for a pass/fail one. Shown while `item` is non-nil; saving writes the result and clears `item`.
 */
private struct AddMarkPopup: ViewModifier {

    @Binding var item: AssessmentItem?
    let onSaved: () -> Void

    func body(content: Content) -> some View {
        content
            .overlay {
                if let item {
                    ZStack {
                        // Dimmed backdrop; tapping it cancels.
                        Color.black.opacity(0.45)
                            .ignoresSafeArea()
                            .onTapGesture { close() }

                        AddMarkCard(item: item, onCancel: close, onSaved: saved)
                        .frame(maxWidth: 340) // Prevents full-screen stretch on wider iPhones
                        .padding(.horizontal, 24)
                        .transition(.scale(scale: 0.9).combined(with: .opacity))
                    }
                    .numberPadDoneBar()
                }
            }
            .animation(.spring(response: 0.3, dampingFraction: 0.72), value: item != nil)
    }

    private func close() {
        withAnimation(.snappy(duration: 0.2)) { item = nil }
    }

    private func saved() {
        close()
        onSaved()
    }
}

// The card inside the pop-up: assessment details, a mark field (or a Pass/Fail choice) and Save/Cancel buttons.
private struct AddMarkCard: View {
    let item: AssessmentItem
    let onCancel: () -> Void
    let onSaved: () -> Void

    @Environment(\.modelContext) private var context
    @FocusState private var isScoreFocused: Bool
    @FocusState private var isOutOfFocused: Bool

    // The raw score the user got, e.g. 17 in "17 out of 20".
    @State private var score: Double?
    // What the assessment was marked out of, e.g. 20 in "17 out of 20".
    @State private var outOf: Double?
    // The pass/fail result picked, or nil until one is chosen.
    @State private var passed: Bool?
    @State private var errorMessage: LocalizedStringKey?

    // The score as a percentage, or nil until both fields hold a usable value.
    private var percentage: Double? {
        guard let score, let outOf, outOf > 0, score >= 0 else { return nil }
        return score / outOf * 100
    }

    var body: some View {
        PlainCard {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {

                    HStack {
                        Text(item.title)
                            .font(.fredoka(.title2, .semibold))
                            .foregroundStyle(Color.textPrimary)
                        
                        Spacer()

                        if item.isPassFail {
                            PlainPill(title: "Pass/fail", bgColor: Color.mintFill)
                        } else {
                            PlainPill(title: "\(item.weight / 100, format: .percent.precision(.fractionLength(0...1)))", bgColor: Color.mintFill)
                        }
                    }
                }

                if item.isPassFail {
                    resultPicker
                } else {
                    markFields
                }

                if let errorMessage {
                    Text(errorMessage)
                        .font(.fredoka(.footnote, .semibold))
                        .foregroundStyle(Color.redFill)
                        .fixedSize(horizontal: false, vertical: true)
                }

                PlainPrimaryButton(title: item.isPassFail ? "Save result" : "Save mark", action: save)

                TextButton(title: "Cancel", color: Color.redFill, action: onCancel)
                    .frame(maxWidth: .infinity)
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 8)
        }
        .onAppear(perform: loadMark)
        .sensoryFeedback(.error, trigger: showsError) { _, newValue in newValue }
    }

    // Pass or Fail. Starts with neither picked for a new result.
    private var resultPicker: some View {
        NeoSegmentedPicker(
            options: ["Pass", "Fail"],
            selection: Binding(
                get: { passed.map { $0 ? "Pass" : "Fail" } ?? "" },
                set: { passed = $0 == "Pass"; errorMessage = nil }
            )
        )
    }

    // Score and out-of fields, with the percentage they come to.
    @ViewBuilder
    private var markFields: some View {
        HStack(alignment: .bottom, spacing: 12) {
            FormField("Your score") {
                TextField("e.g. 17", value: $score, format: .number)
                    .keyboardType(.decimalPad)
                    .focused($isScoreFocused)
                    .foregroundStyle(Color.textPrimary)
            }
            .numberPadFocus(isScoreFocused)

            FormField("Out of") {
                TextField("e.g. 20", value: $outOf, format: .number)
                    .keyboardType(.decimalPad)
                    .focused($isOutOfFocused)
                    .foregroundStyle(Color.textPrimary)
            }
            .numberPadFocus(isOutOfFocused)
        }

        // Live conversion so the user sees the percentage that will be saved.
//        if let percentage {
//            Text("That's \(percentage / 100, format: .percent.precision(.fractionLength(0...1)))")
//                .font(.fredoka(.headline, .bold))
//                .foregroundStyle(Color.textPrimary)
//                .contentTransition(.numericText())
//                .animation(.snappy, value: percentage)
//        }
    }

    private var showsError: Bool { errorMessage != nil }

    // Prefills the score the user last entered and opens the keyboard. Marks saved before the raw score was stored only have a percentage, so those are shown out of 100.
    private func loadMark() {
        if item.isPassFail {
            passed = item.passed
            return
        }
        if let markScore = item.markScore, let markOutOf = item.markOutOf {
            score = markScore
            outOf = markOutOf
        } else if let mark = item.mark {
            score = mark
            outOf = 100
        }
        isScoreFocused = true
    }

    private func save() {
        if item.isPassFail {
            guard let passed else {
                errorMessage = "Choose Pass or Fail."
                return
            }
            item.passed = passed
            AppSync.dataChanged(in: context)
            onSaved()
            return
        }

        guard let outOf, outOf > 0 else {
            errorMessage = "Enter what the assessment was marked out of."
            return
        }

        guard let score, score >= 0, score <= outOf else {
            errorMessage = "Your score must be between 0 and what it was out of."
            return
        }

        // Marks are stored as a percentage everywhere else in the app.
        item.mark = score / outOf * 100
        item.markScore = score
        item.markOutOf = outOf
        AppSync.dataChanged(in: context)
        onSaved()
    }
}

extension View {

    // Presents the add-mark pop-up for `item` while it is non-nil. `onSaved` runs after the mark is saved.
    func addMarkPopup(item: Binding<AssessmentItem?>, onSaved: @escaping () -> Void = {}) -> some View {
        self.modifier(AddMarkPopup(item: item, onSaved: onSaved))
    }
}

#Preview {
    @Previewable @State var item: AssessmentItem? = AssessmentItem(title: "Assignment 1", weight: 25, dueDate: .now)

    Button("Add mark") { item = AssessmentItem(title: "Assignment 1", weight: 25, dueDate: .now) }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.screenBackground)
        .addMarkPopup(item: $item)
        .modelContainer(EmptyPreviewData.container)
}

#Preview("Pass/fail") {
    @Previewable @State var item: AssessmentItem? = AssessmentItem(title: "Lab safety induction", weight: 0, dueDate: .now, isPassFail: true)

    Color.screenBackground
        .ignoresSafeArea()
        .addMarkPopup(item: $item)
        .modelContainer(EmptyPreviewData.container)
}
