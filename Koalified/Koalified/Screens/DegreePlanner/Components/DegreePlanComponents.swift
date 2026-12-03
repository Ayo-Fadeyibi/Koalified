//
//  DegreePlanComponents.swift
//  Koalified
//
//  Small pieces shared by the degree plan screens.
//

import SwiftUI

/// Small all-caps heading at the top of a card, e.g. "CUMULATIVE GPA".
struct DegreeSectionLabel: View {
    let title: LocalizedStringKey

    init(_ title: LocalizedStringKey) {
        self.title = title
    }

    var body: some View {
        Text(title)
            .font(.fredoka(.subheadline, .bold))
            .textCase(.uppercase)
            .kerning(0.5)
            .foregroundStyle(Color.textPrimary)
    }
}

/// A small rounded chip, e.g. a grade or "ON TRACK".
struct DegreeChip: View {
    let title: LocalizedStringKey
    var bgColor: Color = Color.tintMint

    var body: some View {
        PlainPill(title: title, bgColor: bgColor, horizontalPadding: 10, verticalPadding: 4)
    }
}

extension Color {
    /// Chip colour for a grade: mint for 6–7, amber for 5, pink for 4 and below.
    static func gradeTint(_ grade: Int) -> Color {
        switch grade {
        case 6...: Color.tintMint
        case 5: Color.tintAmber
        default: Color.tintPink
        }
    }
}

/// A big number with a smaller suffix beside it, e.g. "5.68 / 7.0".
struct BigNumber: View {
    let value: String
    let suffix: LocalizedStringKey
    var size: Font.TextStyle = .largeTitle

    var body: some View {
        HStack(alignment: .lastTextBaseline, spacing: 6) {
            Text(value)
                .font(.fredoka(size, .bold))
                .foregroundStyle(Color.textPrimary)
            Text(suffix)
                .font(.fredoka(.callout))
                .foregroundStyle(Color.textSecondary)
        }
    }
}

/// A filled progress bar with the ink outline. `marker` draws a thin line at that fraction, e.g. a target.
struct DegreeProgressBar: View {
    /// 0...1
    let progress: Double
    var marker: Double? = nil

    /// Fills from empty the first time the bar appears.
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Rectangle().fill(Color.textSecondary.opacity(0.18))
                Rectangle()
                    .fill(Color.mintFill)
                    .frame(width: proxy.size.width * (shown || reduceMotion ? min(max(progress, 0), 1) : 0))
                if let marker {
                    Rectangle()
                        .fill(Color.inkBorder)
                        .frame(width: 3)
                        .offset(x: proxy.size.width * min(max(marker, 0), 1) - 1.5)
                }
            }
        }
        .frame(height: 14)
        .clipShape(RoundedRectangle(cornerRadius: 7))
        .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(Color.inkBorder, lineWidth: 2))
        .onAppear {
            guard !shown else { return }
            withAnimation(.easeOut(duration: 0.7).delay(0.2)) { shown = true }
        }
        .animation(.easeOut(duration: 0.4), value: progress)
        .accessibilityElement()
        .accessibilityValue(Text(progress, format: .percent.precision(.fractionLength(0))))
    }
}

/// "40 of 64 units" with the percentage and a progress bar.
struct UnitsProgress: View {
    let done: Int
    let total: Int

    private var fraction: Double { total > 0 ? Double(done) / Double(total) : 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("\(done) of \(total) units")
                Spacer()
                Text(fraction, format: .percent.precision(.fractionLength(0)))
            }
            .font(.fredoka(.subheadline, .semibold))
            .foregroundStyle(Color.textPrimary)

            DegreeProgressBar(progress: fraction)
        }
    }
}

extension View {
    /// Centres a card's content and its text lines.
    func centredInCard() -> some View {
        frame(maxWidth: .infinity, alignment: .center)
            .multilineTextAlignment(.center)
    }
}

/// A tinted note with a bold title and the message under it, e.g. "You can change this later".
struct DegreeInfoCard: View {
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    var bgColor: Color = Color.tintAmber

    var body: some View {
        PlainCard(bgColor: bgColor) {
            Text(title)
                .font(.fredoka(.title3, .bold))
                .foregroundStyle(Color.textPrimary)
            Text(message)
                .secondaryTextStyling()
        }
    }
}

/// A course code and a line of detail under it, with something trailing (usually a chip).
struct DegreeCourseRow<Trailing: View>: View {
    let code: String
    let detail: String
    @ViewBuilder let trailing: Trailing

    var body: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 0) {
                Text(code)
                    .font(.fredoka(.subheadline, .semibold))
                    .foregroundStyle(Color.textPrimary)
                Text(detail)
                    .font(.fredoka(.caption))
                    .foregroundStyle(Color.textSecondary)
            }
            Spacer(minLength: 0)
            trailing
        }
        .accessibilityElement(children: .combine)
    }
}

/// The units menu behind the "Edit" / "Change" pill on the program cards.
struct TotalUnitsMenu: View {
    let title: LocalizedStringKey
    private let degree = DegreeSettings()

    var body: some View {
        Menu {
            Picker("Units in your degree",
                   selection: Binding(get: { degree.totalUnits }, set: { degree.plan.totalUnits = $0 })) {
                // Includes the current size, which may come from a program preset (e.g. 80) that isn't a standard choice.
                ForEach(Set(DegreePlan.unitChoices + [degree.totalUnits]).sorted(), id: \.self) { units in
                    Text("\(units) units").tag(units)
                }
            }
        } label: {
            DegreeChip(title: title)
        }
        .accessibilityLabel(Text("Units in your degree"))
    }
}

/// Lays children out left to right, wrapping onto new lines, e.g. course chips on the roadmap.
struct FlowLayout: SwiftUI.Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: LayoutSubviews, cache: inout ()) -> CGSize {
        let rows = arrange(subviews, width: proposal.width ?? .infinity)
        let height = rows.last.map { $0.y + $0.height } ?? 0
        return CGSize(width: proposal.width ?? rows.map(\.width).max() ?? 0, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: LayoutSubviews, cache: inout ()) {
        for row in arrange(subviews, width: bounds.width) {
            var x = bounds.minX
            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: bounds.minY + row.y), proposal: .unspecified)
                x += size.width + spacing
            }
        }
    }

    private struct Row {
        var indices: [Int] = []
        var y: CGFloat = 0
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func arrange(_ subviews: LayoutSubviews, width: CGFloat) -> [Row] {
        var rows: [Row] = []
        var current = Row()
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            if !current.indices.isEmpty, current.width + spacing + size.width > width {
                rows.append(current)
                current = Row(y: current.y + current.height + spacing)
            }
            current.width += (current.indices.isEmpty ? 0 : spacing) + size.width
            current.height = max(current.height, size.height)
            current.indices.append(index)
        }
        if !current.indices.isEmpty { rows.append(current) }
        return rows
    }
}

/// Lays out a degree plan screen: big title, scrolling content, and an optional button pinned at the bottom.
/// Only actions (e.g. Save) go in the footer as a `PrimaryButton`; links to other screens are a
/// `SecondaryButton` in the content.
struct DegreeScreen<Content: View, Footer: View>: View {
    let title: LocalizedStringKey
    @ViewBuilder let content: Content
    @ViewBuilder let footer: Footer

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(title)
                .primaryTextStyling()

            ScrollView {
                VStack(alignment: .leading, spacing: Layout.sectionSpacing) {
                    content
                }
                .padding(.bottom, 24)
                // The scroll view clips at its edges, which cut off the outer half of full-width borders.
                // Inset the content and pull the scroll view out by the same amount so borders draw in full.
                .padding(.horizontal, 4)
            }
            .padding(.horizontal, -4)
            .scrollIndicators(.hidden)

            // Keeps the button clear of the tab bar.
            footer
                .padding(.bottom, 16)
        }
        .mainContainerStyling()
    }
}

extension DegreeScreen where Footer == EmptyView {
    init(title: LocalizedStringKey, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
        self.footer = EmptyView()
    }
}
