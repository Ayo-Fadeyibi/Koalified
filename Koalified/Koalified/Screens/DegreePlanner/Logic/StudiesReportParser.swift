import Foundation

enum StudiesReportParser {
    enum ParseError: LocalizedError {
        case noSemestersFound

        var errorDescription: String? {
            switch self {
            case .noSemestersFound:
                "Could not find any semester records in this Studies Report."
            }
        }
    }

    static func parse(_ rawText: String) throws -> Report {
        let lines = rawText
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        // 1. Regex patterns tailored to UQ Studies Report lines
        // Matches "Sem 1 2024", "Sem 2 2024", or "Summer Sem 2025" (even after "- - - - Beginning of...")
        let termRegex = /\b(Sem\s*[12]|Summer(?:\s+Sem)?)\s+(\d{4})\b/

        // Matches "Program : B Engineering(Hons)"
        let programRegex = /^Program\s*:\s*(.+)$/

        // Matches "Plan : Software Engineering Specialisation"
        let planRegex = /^Plan\s*:\s*(.+)$/

        // Graded course row:
        // "CHEM 1100 Chemistry 1 2.00 2.00 5 10.000"
        let gradedCourseRegex = /^([A-Z]{4})\s+(\d{4}[A-Z]?)\s+(.+?)\s+(\d+\.\d+)\s+\d+\.\d+\s+([1-7PNWKXSTG])\s+\d+\.\d+$/

        // In-progress course row (no grade yet):
        // "COMP 3506 Algorithms and Data Structures 2.00"
        let ungradedCourseRegex = /^([A-Z]{4})\s+(\d{4}[A-Z]?)\s+(.+?)\s+(\d+\.\d+)$/

        // Matches "TERM GPA : 4.750 TERM TOTALS : 8.00 8.00 38.000"
        let termTotalsRegex = /^TERM GPA\s*:\s*(\d+\.\d+)\s+TERM TOTALS\s*:\s*(\d+\.\d+)/

        // Matches "CUM GPA : 5.550 CUM TOTALS : 40.00 40.00 222.000"
        let cumGpaRegex = /^CUM GPA\s*:\s*(\d+\.\d+)/

        // 2. Working state while scanning top-to-bottom
        var semesters: [SemesterData] = []
        var latestProgramName = "Unknown Program"
        var cgpa: Double = 0.0

        var currentTerm: (term: Term, year: Int)?
        var currentProgram: String = ""
        var currentPlan: String?
        var currentCourses: [CourseMark] = []

        func flushCurrentSemester(gpa: Double = 0.0, unitTotal: Int? = nil) {
            guard let active = currentTerm else { return }
            let computedUnits = unitTotal ?? currentCourses.reduce(0) { $0 + $1.unit }
            semesters.append(
                SemesterData(
                    programName: currentProgram.isEmpty ? latestProgramName : currentProgram,
                    plan: currentPlan,
                    semester: active.term,
                    year: active.year,
                    courseDetail: currentCourses,
                    gpa: gpa,
                    unitTotal: computedUnits
                )
            )
            currentTerm = nil
            currentPlan = nil
            currentCourses = []
        }

        // 3. Scan every line
        for line in lines {
            if let match = line.firstMatch(of: termRegex) {
                // If a previous semester somehow lacked a TERM TOTALS line, save it before starting the next
                if currentTerm != nil {
                    flushCurrentSemester()
                }
                let rawTerm = String(match.output.1)
                let year = Int(match.output.2) ?? 0
                currentTerm = (mapTerm(rawTerm), year)
                continue
            }

            if let match = line.wholeMatch(of: programRegex) {
                let program = String(match.output.1)
                currentProgram = program
                latestProgramName = program
                continue
            }

            if let match = line.wholeMatch(of: planRegex) {
                currentPlan = String(match.output.1)
                continue
            }

            if let match = line.wholeMatch(of: gradedCourseRegex) {
                let code = "\(match.output.1)\(match.output.2)" // e.g. "CHEM1100"
                let units = Int(Double(match.output.4) ?? 0)
                let gradeStr = String(match.output.5)

                if let grade = UQGrade(rawValue: gradeStr) {
                    currentCourses.append(
                        CourseMark(courseCode: code,
                                   courseTitle: String(match.output.3),
                                   unit: units,
                                   grade: grade,
                                   rawGrade: gradeStr)
                    )
                }
                continue
            }

            if let match = line.wholeMatch(of: ungradedCourseRegex) {
                // In-progress courses (like Sem 2 2026) have no grade yet; kept with `grade: nil`.
                currentCourses.append(
                    CourseMark(courseCode: "\(match.output.1)\(match.output.2)",
                               courseTitle: String(match.output.3),
                               unit: Int(Double(match.output.4) ?? 0),
                               grade: nil,
                               rawGrade: "")
                )
                continue
            }

            if let match = line.firstMatch(of: termTotalsRegex) {
                let gpa = Double(match.output.1) ?? 0.0
                let attemptedUnits = Int(Double(match.output.2) ?? 0)
                flushCurrentSemester(gpa: gpa, unitTotal: attemptedUnits)
                continue
            }

            if let match = line.firstMatch(of: cumGpaRegex) {
                cgpa = Double(match.output.1) ?? cgpa
                continue
            }
        }

        // Flush any trailing semester if the PDF ended without TERM TOTALS
        if currentTerm != nil {
            flushCurrentSemester()
        }

        guard !semesters.isEmpty else {
            throw ParseError.noSemestersFound
        }

        return Report(
            programName: latestProgramName,
            cgpa: cgpa,
            semesters: semesters,
            importedAt: .now
        )
    }

    private static func mapTerm(_ raw: String) -> Term {
        let normalized = raw.lowercased()
        if normalized.contains("1") { return .S1 }
        if normalized.contains("2") { return .S2 }
        return .S3 // Summer
    }
}
