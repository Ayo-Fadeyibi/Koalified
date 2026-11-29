//
//  Layout.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 24/10/2026.
//

import SwiftUI

/// Shared sizes and spacing so every screen looks consistent.
enum Layout {
    // Corner radii
    static let radiusSmall: CGFloat = 12    // buttons, option rows
    static let radiusCard: CGFloat = 14     // cards
    static let radiusLarge: CGFloat = 30    // widgets and big panels

    // Neo-brutalist box style
    static let borderWidth: CGFloat = 2     // thick dark outline
    static let shadowOffset: CGFloat = 4    // hard shadow, down and to the right

    // Spacing
    static let screenPadding: CGFloat = 16
    static let sectionSpacing: CGFloat = 12

    // Spacing scale (4-pt grid). Prefer these over one-off numbers.
    static let spaceXS: CGFloat = 4     // label to its value
    static let spaceS: CGFloat = 8      // inside a row
    static let spaceM: CGFloat = 12     // between rows and groups
    static let spaceL: CGFloat = 16     // card padding
    static let spaceXL: CGFloat = 24    // between cards

    /// Smallest comfortable tap area (Apple HIG).
    static let minTapTarget: CGFloat = 44

    // Floating add button
    static let fabSize: CGFloat = 56
}
