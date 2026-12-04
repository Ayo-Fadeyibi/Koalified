//
//  CalendarTabContent.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 25/10/2026.
//

import SwiftUI
import SwiftData

/// The Timetable tab: a fixed header above a scrolling weekly grid of classes (or a single day) and an add-class button.
struct CalendarTabContent: View {
    
    @State private var activeSheet: ActiveSheet?

    var body: some View {
        NavigationStack {
            // The header and week controls stay put; only the timetable and button below them scroll.
            ZStack(alignment: .bottomTrailing) {
                VStack(alignment: .leading, spacing: 16) {
                    AppHeader(onAdd: { activeSheet = .addMenu })
                        .padding(.bottom, 10)

                    // Week controls are fixed; the grid and the button scroll beneath them.
                    WeekGridView()
                }
                .padding([.horizontal, .top], Layout.screenPadding)
                // Let the scrolling content run behind the tab bar instead of stopping above it.
                // Applied to the content only, so the button stays above the tab bar.
                .ignoresSafeArea(edges: .bottom)
                .background(Color.screenBackground)
            }
            .toolbar(.hidden, for: .navigationBar)
            .addMenuSheets($activeSheet)
            .profileDestination()
        }
    }
}

#Preview {
    CalendarTabContent()
        .modelContainer(PreviewData.container)
}
