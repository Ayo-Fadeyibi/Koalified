//
//  Report.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 28/11/2026.
//

import Foundation
import SwiftData

// University of Queensland (UQ) academic transcript grades and administrative codes.
enum UQGrade: String, CaseIterable, Identifiable, Codable, Hashable {
    case seven = "7"
    case six = "6"
    case five = "5"
    case four = "4"
    case three = "3"
    case two = "2"
    case one = "1"
    case pass = "P"
    case fail = "N"
    case withdrawn = "W"
    case withdrawnFail = "K"
    case supplementary = "S"
    case deferred = "X"
    case creditTransfer = "T"

    var id: String { rawValue }

    // Numeric weight used in UQ GPA calculation, or `nil` if excluded from GPA.
    var gpaPoints: Double? {
        switch self {
        case .seven: 7
        case .six:   6
        case .five:  5
        case .four:  4
        case .three: 3
        case .two:   2
        case .one:   1
        case .withdrawnFail: 0
        case .pass, .fail, .withdrawn, .supplementary, .deferred, .creditTransfer:
            nil
        }
    }
}

struct CourseMark: Codable, Hashable, Identifiable {
    var id: String { courseCode }
    var courseCode: String
    var courseTitle: String?
    var unit: Int
    var grade: UQGrade?
    var rawGrade: String
}

struct SemesterData: Codable, Hashable, Identifiable {
    var id: String { "\(year)-\(semester)" }
    var programName: String
    var plan: String?
    var semester: Term
    var year: Int
    var courseDetail: [CourseMark]
    var gpa: Double
    var unitTotal: Int
}

/**
 This contains all data extracted from the studies report
 */
@Model
final class Report {
    var programName: String
    var cgpa: Double
    var semesters: [SemesterData]
    var importedAt: Date

    init(
        programName: String,
        cgpa: Double,
        semesters: [SemesterData],
        importedAt: Date = .now
    ) {
        self.programName = programName
        self.cgpa = cgpa
        self.semesters = semesters
        self.importedAt = importedAt
    }
}


