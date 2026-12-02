//
//  CardSectionHeader.swift
//  Koalified
//

import SwiftUI

/**
 The title row at the top of a course-detail card: a Fredoka title, an optional one-line summary underneath, and, when `isExpanded` is passed, a chevron that folds the card. The whole row is the tap target.
 */
struct CardSectionHeader: View {
    let title: LocalizedStringKey
    var subtitle: Text? = nil
    var isExpanded: Binding<Bool>? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if let isExpanded {
            Button {
                withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .snappy(duration: 0.35)) {
                    isExpanded.wrappedValue.toggle()
                }
            } label: {
                row(isExpanded: isExpanded.wrappedValue)
            }
            .buttonStyle(.plain)
            .accessibilityValue(isExpanded.wrappedValue ? Text("Expanded") : Text("Collapsed"))
            .accessibilityHint(isExpanded.wrappedValue ? Text("Hides this section") : Text("Shows this section"))
            .sensoryFeedback(.selection, trigger: isExpanded.wrappedValue)
        } else {
            row(isExpanded: nil)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
        }
    }

    private func row(isExpanded: Bool?) -> some View {
        HStack(alignment: .center, spacing: Layout.spaceS) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.fredoka(.title3, .bold))
                    .foregroundStyle(Color.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                if let subtitle {
                    subtitle
                        .font(.fredoka(.footnote, .medium))
                        .foregroundStyle(Color.textSecondary)
                        .lineLimit(2)
                }
            }

            Spacer(minLength: 0)

            if let isExpanded {
                // Points down when closed ("tap to open") and turns to point up when open.
                Image(systemName: "chevron.down")
                    .font(.body.weight(.bold))
                    .foregroundStyle(Color.textPrimary)
                    .rotationEffect(.degrees(isExpanded ? 180 : 0))
                    .frame(width: Layout.minTapTarget, height: Layout.minTapTarget)
                    .padding(.trailing, -12)   // optical: keeps the chevron in line with the card's edge
                    .accessibilityHidden(true)
            }
        }
        .frame(minHeight: Layout.minTapTarget)
        .contentShape(Rectangle())
    }
}

#Preview {
    @Previewable @State var open = true
    VStack(spacing: 16) {
        PlainCard { CardSectionHeader(title: "Assessments", subtitle: Text("4 assessments · 85% of grade set"), isExpanded: $open) }
        PlainCard { CardSectionHeader(title: "Projected grade") }
    }
    .padding()
    .background(Color.screenBackground)
}
