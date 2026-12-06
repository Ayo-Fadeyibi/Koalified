//
//  SampleDataBanner.swift
//  Koalified
//

import SwiftUI
import SwiftData

/// Shown while sample data is loaded, so it's never mistaken for the student's own, with a way to remove it.
struct SampleDataBanner: View {
    @Environment(\.modelContext) private var context
    @AppStorage(DemoData.isLoadedKey) private var isUsingSampleData = false
    @AppStorage(RootView.tabsResetKey) private var tabsReset = 0
    @State private var showConfirm = false

    var body: some View {
        if isUsingSampleData {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Sample data")
                        .font(.fredoka(.subheadline, .bold))
                        .foregroundStyle(Color.textPrimary)
                    Text("Made-up courses to explore with.")
                        .font(.fredoka(.caption))
                        .foregroundStyle(Color.textSecondary)
                }
                Spacer(minLength: 0)
                PlainPillButton(title: "Remove", verticalPadding: 6) { showConfirm = true }
                    .accessibilityLabel(Text("Remove sample data"))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Color.tintAmber, in: RoundedRectangle(cornerRadius: Layout.radiusCard))
            .overlay(RoundedRectangle(cornerRadius: Layout.radiusCard)
                .strokeBorder(Color.inkBorder, lineWidth: Layout.borderWidth))
            .confirmationDialog("Remove sample data?", isPresented: $showConfirm, titleVisibility: .visible) {
                Button("Remove sample data", role: .destructive) {
                    DemoData.remove(from: context)
                    // Rebuild the tabs so no screen is left showing a deleted course.
                    tabsReset += 1
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("The sample courses and anything you added to them will be deleted. Courses you added yourself stay.")
            }
        }
    }
}
