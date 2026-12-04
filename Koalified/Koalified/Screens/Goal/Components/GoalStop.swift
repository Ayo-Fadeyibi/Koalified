//
//  GoalStop.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 2/12/2026.
//

import SwiftUI

/// One stop on the goal path.
struct GoalStop: Identifiable {
    enum Node { case check, text(String) }

    let id: String
    let title: String
    let chip: LocalizedStringKey
    let chipColour: Color
    var lines: [String] = []
    /// 0...1; nil hides the bar.
    var progress: Double? = nil
    let node: Node
    let nodeColour: Color
    /// Finished stops get a solid line to the next stop; the rest are dashed.
    var isDone = false
}

extension GoalStop {
    /// How a course is going against a target grade.
    static func course(_ course: Course, target: Int) -> GoalStop {
        let marked = course.assessments.filter { !$0.isPassFail && $0.mark != nil }.count
        let total = course.assessments.filter { !$0.isPassFail }.count
        let markedLine = total > 0
            ? String(localized: "\(marked) of \(total) marked")
            : String(localized: "No assessments yet")
        let progress: Double? = total > 0 ? Double(marked) / Double(total) : nil

        let average = course.averageSoFar
        let grade = average.map(uqGrade(forPercent:))

        // Everything marked: the grade is final.
        if total > 0, marked == total, let grade {
            let reached = grade >= target
            return GoalStop(id: course.courseCode, title: course.courseCode,
                            chip: reached ? "Reached" : "Missed",
                            chipColour: reached ? .mintFill : .tintPink,
                            lines: [String(localized: "Target \(target) · you got \(grade)"), markedLine],
                            progress: progress,
                            node: reached ? .check : .text("\(grade)"),
                            nodeColour: reached ? .mintFill : .tintPink, isDone: true)
        }

        let needed = course.requiredPercent(for: target)
        let neededLine: String
        let chip: LocalizedStringKey
        let colour: Color

        if let grade, grade >= target {
            chip = "On track"
            colour = .tintMint
            neededLine = needed.map { String(localized: "Target \(target) · need \(percentText($0.rounded(.up))) on the rest") }
                ?? String(localized: "Target \(target) · locked in")
        } else if let needed {
            chip = grade == nil ? "Not started" : "A stretch"
            colour = grade == nil ? .cardSurface : .tintAmber
            neededLine = String(localized: "Target \(target) · need \(percentText(needed.rounded(.up))) on the rest")
        } else {
            chip = "Out of reach"
            colour = .tintPink
            neededLine = String(localized: "Target \(target) · no longer reachable")
        }

        return GoalStop(id: course.courseCode, title: course.courseCode,
                        chip: chip, chipColour: colour,
                        lines: [neededLine, markedLine], progress: progress,
                        node: .text("\(target)"), nodeColour: colour)
    }

    /// A finished semester from a report against the degree target.
    static func semester(_ semester: SemesterData, target: Double) -> GoalStop {
        let reached = semester.gpa >= target
        let gpa = semester.gpa.formatted(.number.precision(.fractionLength(1)))
        return GoalStop(id: semester.id, title: "\(semester.semester.label), \(semester.year)",
                        chip: reached ? "Above target" : "Below target",
                        chipColour: reached ? .mintFill : .tintPink,
                        lines: [String(localized: "GPA \(gpa) · \(semester.unitTotal) units")],
                        node: reached ? .check : .text(gpa),
                        nodeColour: reached ? .mintFill : .tintPink, isDone: true)
    }

    /// The semester in progress, from its courses' live GPA. Nil when there are no courses this semester.
    static func currentSemester(_ courses: [Course], target: Double) -> GoalStop? {
        guard let first = courses.first else { return nil }
        let live = courses.liveGPA
        let onTrack = live.map { $0 >= target } ?? false
        let averageMarked = courses.reduce(0) { $0 + $1.percentMarked } / courses.count
        let colour: Color = live == nil ? .cardSurface : (onTrack ? .tintMint : .tintAmber)

        return GoalStop(
            id: "current", title: first.semesterLabel,
            chip: live == nil ? "Not started" : (onTrack ? "On track" : "A stretch"),
            chipColour: colour,
            lines: [live.map { String(localized: "Live GPA \($0.formatted(.number.precision(.fractionLength(1))))") }
                        ?? String(localized: "No marks yet"),
                    String(localized: "\(percentText(Double(averageMarked))) marked")],
            progress: Double(averageMarked) / 100,
            node: .text(live?.formatted(.number.precision(.fractionLength(1))) ?? "–"),
            nodeColour: colour)
    }
}
