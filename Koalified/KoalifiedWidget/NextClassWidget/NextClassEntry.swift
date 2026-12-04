//
//  NextClassEntry.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 18/11/2026.
//

import WidgetKit

struct NextClassEntry: TimelineEntry {
    let date: Date
    let next: ClassSnapshot?
    /// False when no classes have ever been imported or added, so the widget can say so.
    var hasTimetable = true
}


