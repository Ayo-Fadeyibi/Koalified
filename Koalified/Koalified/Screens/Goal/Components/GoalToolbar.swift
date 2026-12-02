//
//  GoalToolbar.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 2/12/2026.
//

import SwiftUI

/// Delete and edit buttons for the goal map's navigation bar.
struct GoalToolbar: ToolbarContent {
    let onDelete: () -> Void
    let onEdit: () -> Void

    var body: some ToolbarContent {
        ToolbarItemGroup(placement: .topBarTrailing) {
            Button(action: onDelete) {
                icon("trash", colour: Color.redFill)
            }
            .accessibilityLabel("Delete goal")

            Button(action: onEdit) {
                icon("square-pen", colour: Color.textPrimary)
            }
            .accessibilityLabel("Edit goal")
        }
    }

    private func icon(_ name: String, colour: Color) -> some View {
        Image(name)
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(width: 24, height: 24)
            .foregroundStyle(colour)
    }
}
