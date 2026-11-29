//
//  WidgetGuideView.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 15/11/2026.
//

import SwiftUI
import WidgetKit

/// Every widget Koalified offers, one page each: swipe sideways for the next widget. Each page shows a
/// live preview of the widget at the top, then what it's for, what each size shows and how to add it.
/// Pushed from Profile, and shown as a sheet (with `onDone`) from the add menu's "Add a widget".
struct WidgetGuideView: View {
    /// Shows a Done button that calls this; nil when the screen is pushed and has a back button.
    var onDone: (() -> Void)? = nil

    @State private var current: WidgetGuideItem = .courses
    /// The size picked on each page, so swiping away and back keeps it.
    @State private var sizes: [WidgetGuideItem: WidgetFamily] = [:]

    private let items = WidgetGuideItem.allCases

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Widgets")
                    .primaryTextStyling()
                Spacer()
                if let onDone {
                    TextButton(title: "Done", action: onDone)
                }
            }

            TabView(selection: $current) {
                ForEach(items) { item in
                    page(item)
                        .tag(item)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            PageDots(count: items.count, current: items.firstIndex(of: current) ?? 0)
                .frame(maxWidth: .infinity)
                .padding(.bottom, 8)
                .accessibilityElement()
                .accessibilityLabel(Text("Widget \((items.firstIndex(of: current) ?? 0) + 1) of \(items.count)"))
        }
        
    }

    // MARK: - Page

    private func page(_ item: WidgetGuideItem) -> some View {
        let family = size(for: item)

        return ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                WidgetPreviewStage(item: item, family: family)

                if item.families.count > 1 {
                    NeoSegmentedPicker(
                        options: item.families.map(\.guideLabel),
                        selection: Binding(
                            get: { family.guideLabel },
                            set: { label in sizes[item] = item.families.first { $0.guideLabel == label } }
                        )
                    ).padding()
                }

                header(item)

                Text(item.summary)
                    .secondaryTextStyling()
                    .fixedSize(horizontal: false, vertical: true)

                detailsCard(item, family: family)
                howToAddCard(item)
            }
            .padding(.top, 4)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
    }

    /// The icon, the widget's name, and the sizes it comes in.
    private func header(_ item: WidgetGuideItem) -> some View {
        HStack(spacing: 12) {

            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(.fredoka(.title2, .bold))
                    .foregroundStyle(Color.textPrimary)
                Text(verbatim: item.families.map(\.guideLabel).joined(separator: " · "))
                    .font(.fredoka(.subheadline, .medium))
                    .foregroundStyle(Color.textSecondary)
            }
        }
    }

    /// What the chosen size shows.
    private func detailsCard(_ item: WidgetGuideItem, family: WidgetFamily) -> some View {
        PlainCard {
            Text("What the \(family.guideLabel.lowercased()) size shows")
                .font(.fredoka(.body, .bold))
                .foregroundStyle(Color.textPrimary)

            ForEach(Array(item.details(for: family).enumerated()), id: \.offset) { _, detail in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Image("circle-check")
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 16, height: 16)
                        .foregroundStyle(Color.accent)
                        .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 5 }
                        .accessibilityHidden(true)
                    Text(detail)
                        .font(.fredoka(.subheadline))
                        .foregroundStyle(Color.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The Home Screen steps, naming this widget.
    private func howToAddCard(_ item: WidgetGuideItem) -> some View {
        PlainCard(bgColor: Color.tintAmber) {
            Text("How to add it")
                .font(.fredoka(.body, .bold))
                .foregroundStyle(Color.textPrimary)

            step(1, Text("Touch and hold an empty spot on your Home Screen until the apps jiggle."))
            step(2, Text("Tap Edit in the top corner, then Add Widget."))
            step(3, Text("Search for Koalified and swipe to \(Text(item.name))."))
            step(4, Text("Pick a size and tap Add Widget."))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func step(_ number: Int, _ text: Text) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(number, format: .number)
                .font(.fredoka(.footnote, .bold))
                .foregroundStyle(Color.textPrimary)
                .frame(width: 22, height: 22)
                .background(Color.cardSurface, in: Circle())
                .overlay(Circle().stroke(Color.inkBorder, lineWidth: 1.5))
                .accessibilityHidden(true)
            text
                .font(.fredoka(.subheadline))
                .foregroundStyle(Color.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    /// The picked size, or medium (else the first size) to start with.
    private func size(for item: WidgetGuideItem) -> WidgetFamily {
        sizes[item] ?? (item.families.contains(.systemMedium) ? .systemMedium : item.families[0])
    }
}

/// A widget drawn at its real size on the Home Screen, then scaled down to fit the space above
/// the details, so every page's card sits in the same place.
private struct WidgetPreviewStage: View {
    let item: WidgetGuideItem
    let family: WidgetFamily

    /// Tall enough for a scaled-down large widget without pushing the details off small phones.
    private let stageHeight: CGFloat = 250

    var body: some View {
        GeometryReader { proxy in
            let size = family.guideSize
            let scale = min(proxy.size.width / size.width, proxy.size.height / size.height, 1)

            item.preview(family)
                // Real widgets get these margins from the system
                .padding(16)
                .frame(width: size.width, height: size.height)
                .background {
                    ZStack {
                        RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.widgetCream)
                        RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Color.inkBorder, lineWidth: 2)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .scaleEffect(scale)
                .frame(width: size.width * scale, height: size.height * scale)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(height: stageHeight)
        .animation(.snappy(duration: 0.25), value: family)
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Preview of the \(family.guideLabel.lowercased()) \(Text(item.name)) widget"))
    }
}

#Preview {
    NavigationStack {
        WidgetGuideView()
    }
}

#Preview("Sheet") {
    WidgetGuideView(onDone: {})
}
