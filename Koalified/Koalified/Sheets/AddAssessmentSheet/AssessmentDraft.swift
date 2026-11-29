//
//  AssessmentDraft.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 28/11/2026.
//

import Foundation

/// An assessment read from a course profile, held for checking and editing before it's saved.
struct AssessmentDraft: Identifiable, Hashable {
    let id = UUID()
    var isIncluded: Bool
    var name: String
    var category: String
    var weight: Double?
    /// Graded as pass or fail. Its `weight` is ignored and saved as 0.
    var isPassFail: Bool
    /// Nil when the profile only gives a week or a note ("Week 5", "Exam Period"), so it has to be picked.
    var dueDate: Date?
    var hurdle: Bool
    var hurdlePercent: Int?
    /// The profile's due-date text, shown so a week label or note can be turned into a date by hand.
    let dueText: String
    /// True when the course already has an assessment with this name.
    let alreadyAdded: Bool

    /// What still has to be filled in before this draft can be saved, or nil when it's ready.
    var problem: String? {
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return "Needs a name" }
        if !isPassFail {
            guard let weight, weight > 0, weight <= 100 else { return "Needs a weight" }
        }
        if dueDate == nil { return "Needs a due date" }
        if hasHurdle {
            guard let hurdlePercent, hurdlePercent > 0, hurdlePercent <= 100 else { return "Needs a hurdle minimum" }
        }
        return nil
    }

    /// Passing is the requirement for pass/fail work, so a hurdle only applies to graded work.
    var hasHurdle: Bool { hurdle && !isPassFail }

    /// The share of the course's grade this takes up: 0 for pass/fail.
    var countedWeight: Double { isPassFail ? 0 : weight ?? 0 }

    /// Percentage-weighted and pass/fail rows are ticked to start with. Formative and other work doesn't
    /// count towards the grade, and rows already in the course would be duplicates.
    init(_ scraped: ScrapedAssessment, course: Course) {
        let existing = Set(course.assessments.map { $0.title.lowercased() })
        name = scraped.task
        category = scraped.category
        weight = scraped.weighting.kind == .percentage ? scraped.weighting.percent : nil
        isPassFail = scraped.weighting.kind == .passFail
        dueDate = Self.dueDate(from: scraped.dueDates, defaultYear: course.year)
        hurdle = scraped.isHurdle
        hurdlePercent = nil
        dueText = scraped.dueDates.map(\.rawText).joined(separator: "\n")
        alreadyAdded = existing.contains(scraped.task.lowercased())
        isIncluded = (scraped.weighting.kind == .percentage || isPassFail) && !alreadyAdded
    }

    // MARK: - Due date

    /// The first entry that holds an actual date. A range ("12/3/2025 – 14/3/2025") is due at its end.
    static func dueDate(from entries: [ScrapedAssessment.DueEntry], defaultYear: Int) -> Date? {
        for entry in entries {
            guard let extracted = entry.extracted else { continue }
            switch entry.kind {
            case .range:
                guard let end = extracted.split(whereSeparator: { "-–—".contains($0) }).last else { continue }
                if let date = parseDate(String(end), defaultYear: defaultYear) { return date }
            case .datetime, .date:
                if let date = parseDate(extracted, defaultYear: defaultYear) { return date }
            case .weekLabel, .note:
                continue
            }
        }
        return nil
    }

    private static let numericDate = try! Regex(#"(\d{1,2})/(\d{1,2})/(\d{4})"#)
    private static let writtenDate = try! Regex(
        #"(\d{1,2})(?:st|nd|rd|th)?\s+(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*\b(?:\s+(\d{2,4})(?![\d:.]|\s*[ap]m))?"#
    ).ignoresCase()
    private static let twelveHourTime = try! Regex(#"(\d{1,2})(?:[:.](\d{2}))?\s*([ap])m"#).ignoresCase()
    private static let twentyFourHourTime = try! Regex(#"(\d{1,2}):(\d{2})"#)
    private static let months = ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"]

    /// Reads "16/08/2024 4:00 pm", "Friday 3rd October, 1.00 pm", "4pm Fri 16 Aug", "26 Feb 18" and similar.
    /// Dates without a year use the course's year; dates without a time are due at 11:59 pm.
    static func parseDate(_ text: String, defaultYear: Int) -> Date? {
        var components = DateComponents()
        var rest = text

        if let match = text.firstMatch(of: numericDate) {
            components.day = Int(match.output[1].substring ?? "")
            components.month = Int(match.output[2].substring ?? "")
            components.year = Int(match.output[3].substring ?? "")
            rest.removeSubrange(match.range)
        } else if let match = text.firstMatch(of: writtenDate),
                  let monthName = match.output[2].substring?.lowercased(),
                  let monthIndex = months.firstIndex(of: monthName) {
            components.day = Int(match.output[1].substring ?? "")
            components.month = monthIndex + 1
            if let yearText = match.output[3].substring, let year = Int(yearText) {
                components.year = year < 100 ? 2000 + year : year
            } else {
                components.year = defaultYear
            }
            rest.removeSubrange(match.range)
        } else {
            return nil
        }

        // The date has been taken out, so its numbers can't be mistaken for a time.
        if let match = rest.firstMatch(of: twelveHourTime), let hour = Int(match.output[1].substring ?? "") {
            let isPM = match.output[3].substring?.lowercased() == "p"
            components.hour = hour % 12 + (isPM ? 12 : 0)
            components.minute = Int(match.output[2].substring ?? "") ?? 0
        } else if let match = rest.firstMatch(of: twentyFourHourTime) {
            components.hour = Int(match.output[1].substring ?? "")
            components.minute = Int(match.output[2].substring ?? "")
        } else {
            components.hour = 23
            components.minute = 59
        }

        // Rejects impossible dates such as 31/02 instead of rolling them into the next month.
        guard components.isValidDate(in: .current) else { return nil }
        return Calendar.current.date(from: components)
    }
}
