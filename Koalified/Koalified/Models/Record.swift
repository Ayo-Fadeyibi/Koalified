//
//  Untitled.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 2/12/2026.
//

import Foundation
import SwiftData

enum GoalKind: String, Codable { case degree, semester, course }
enum GoalOutcome: String, Codable { case achieved, missed, replaced, removed }

@Model
final class GoalRecord {
    var kindRaw: String
    var outcomeRaw: String
    var label: String        // "Semester 2 2026", "COMP3506", "Degree"
    var target: Double
    var achieved: Double?    // the value when the record was written, nil if unknown
    var recordedAt: Date

    init(kind: GoalKind, outcome: GoalOutcome, label: String,
         target: Double, achieved: Double?) {
        self.kindRaw = kind.rawValue
        self.outcomeRaw = outcome.rawValue
        self.label = label
        self.target = target
        self.achieved = achieved
        self.recordedAt = .now
    }
}
