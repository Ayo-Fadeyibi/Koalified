//
//  AppHeader.swift
//  Koalified
//
//  The header shared by every tab: degree plan, assessment wallet and add on the left, profile on the right.
//

import SwiftUI

/// Screens the header can push onto a tab's stack. `profileDestination()` registers them.
enum HeaderDestination: Hashable {
    case wallet
    /// A course's detail, e.g. from an upcoming assessment.
    case course(Course)
}

struct AppHeader: View {
    /// What the + button does; screens with nothing to add leave it out.
    var onAdd: (() -> Void)? = nil
    /// Spoken by VoiceOver; says what gets added when it isn't obvious from the screen.
    var addLabel: LocalizedStringKey = "Add"
    @State private var showDegreePlan = false

    var body: some View {
        HStack(spacing: 10) {
            Button { showDegreePlan = true } label: {
                GlassIconLabel(image: "file-chart-column")
            }
            .buttonStyle(.pressable)
            .accessibilityLabel(Text("Degree plan"))
            .tourTarget(.degreePlan)

            NavigationLink(value: HeaderDestination.wallet) {
                GlassIconLabel(image: "credit-card")
            }
            .buttonStyle(.pressable)
            .accessibilityLabel(Text("Assessment wallet"))
            .tourTarget(.wallet)

            if let onAdd {
                Button(action: onAdd) {
                    Image(systemName: "plus")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(Color.textPrimary)
                        .frame(width: 48, height: 48)
                        .headerGlass(Circle())
                        .contentShape(Circle())
                }
                .buttonStyle(.pressable)
                .accessibilityLabel(Text(addLabel))
                .tourTarget(.add)
            }

            Spacer()

            ProfileAvatarButton()
                .tourTarget(.profile)
        }
        // The degree plan has its own navigation, so it covers the screen instead of being pushed.
        .fullScreenCover(isPresented: $showDegreePlan) {
            DegreePlanScreen()
        }
    }
}

/// A 48-pt round Liquid Glass button face holding an asset-catalog icon.
struct GlassIconLabel: View {
    let image: String

    var body: some View {
        Image(image)
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(width: 22, height: 22)
            .foregroundStyle(Color.textPrimary)
            .frame(width: 48, height: 48)
            .headerGlass(Circle())
            .contentShape(Circle())
    }
}

extension View {
    /// Liquid Glass on iOS 26 and later; an outlined card surface before that.
    @ViewBuilder
    func headerGlass(_ shape: some InsettableShape) -> some View {
        if #available(iOS 26.0, *) {
            glassEffect(.regular.interactive(), in: shape)
        } else {
            background(Color.cardSurface, in: shape)
                .overlay(shape.strokeBorder(Color.inkBorder, lineWidth: 2))
        }
    }
}

#Preview {
    NavigationStack {
        AppHeader()
            .padding()
            .frame(maxHeight: .infinity, alignment: .top)
            .background(Color.screenBackground)
    }
}
