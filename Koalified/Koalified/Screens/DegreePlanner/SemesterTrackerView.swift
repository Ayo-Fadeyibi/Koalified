//
//  SemesterTrackerView.swift
//  Koalified
//

import SwiftUI
import SwiftData

/// Your semester: a live GPA from this semester's marks against the target, and how each course is going.
struct SemesterTrackerView: View {
    @Query private var courses: [Course]
    @Query(sort: \Report.importedAt, order: .reverse) private var reports: [Report]
    private let degree = DegreeSettings()
    private var targetGPA: Double { degree.targetGPA }
    private var totalUnits: Int { degree.totalUnits }

    @Binding var path: NavigationPath

    private var current: [Course] { courses.currentSemester }

    /// The grade each course needs to keep the semester on target.
    private var targetGrade: Int { Int(targetGPA.rounded(.up)) }

    var body: some View {
        DegreeScreen(title: "Your semester") {
            liveGPACard.appearAnimation(order: 0)

            if !current.isEmpty {
                coursesCard.appearAnimation(order: 1)
            }

            if reports.isEmpty {
                DegreeInfoCard(title: "This becomes your first report",
                               message: "When results are released, this semester moves into your analytics.")
                    .appearAnimation(order: 2)
            }

            SecondaryButton(title: "Open the what-if planner") {
                path.append(CoursesDestination.whatIf)
            }
        }
    }

    // MARK: - Live GPA

    /// Heading on the left with the advice chip in the top-right corner, then the live GPA and its bar.
    private var liveGPACard: some View {
        PlainCard {
            HStack(alignment: .center) {
                if let first = current.first {
                    DegreeSectionLabel("Live GPA · \(first.term.label)")
                } else {
                    DegreeSectionLabel("Live GPA")
                }
                Spacer(minLength: 8)
                if let live = current.liveGPA {
                    if let needed = reports.first?.requiredAverage(for: targetGPA, totalUnits: totalUnits), needed <= 7 {
                        DegreeChip(title: "Aim for \(max(needed, 1).formatted(.number.precision(.fractionLength(1)))) on the rest",
                                   bgColor: Color.tintAmber)
                    } else if live >= targetGPA {
                        DegreeChip(title: "On track")
                    }
                }
            }

            if let live = current.liveGPA {
                BigNumber(value: live.formatted(.number.precision(.fractionLength(1))),
                          suffix: "/ target \(targetGPA.formatted(.number.precision(.fractionLength(1))))")
                DegreeProgressBar(progress: live / 7, marker: targetGPA / 7)
            } else {
                Text("Add marks to your courses to see a live GPA.")
                    .secondaryTextStyling()
            }
        }
    }

    // MARK: - Courses

    private var coursesCard: some View {
        PlainCard {
            DegreeSectionLabel("Courses")

            ForEach(current) { course in
                DegreeCourseRow(code: course.courseCode, detail: detail(for: course)) {
                    status(for: course)
                }
            }
        }
    }

    /// e.g. "Avg 67% · 30% marked · Plan 75%"; the plan is the mark saved in the what-if planner.
    private func detail(for course: Course) -> String {
        var parts: [String] = []
        if let average = course.averageSoFar {
            parts.append(String(localized: "Avg \(Int(average.rounded()))%"))
            parts.append(String(localized: "\(course.percentMarked)% marked"))
        } else {
            parts.append(String(localized: "No marks yet"))
        }
        if let planned = degree.plannedMarks[course.courseCode] {
            parts.append(String(localized: "Plan \(Int(planned))%"))
        }
        return parts.joined(separator: " · ")
    }

    @ViewBuilder
    private func status(for course: Course) -> some View {
        if let average = course.averageSoFar, uqGrade(forPercent: average) >= targetGrade {
            DegreeChip(title: "On track")
                .textCase(.uppercase)
        } else if let needed = course.requiredPercent(for: targetGrade) {
            DegreeChip(title: "Needs \(Int(needed.rounded(.up)))%", bgColor: Color.tintAmber)
                .textCase(.uppercase)
        } else if course.averageSoFar != nil {
            DegreeChip(title: "Out of reach", bgColor: Color.tintPink)
                .textCase(.uppercase)
        }
    }
}

#Preview {
    NavigationStack {
        SemesterTrackerView(path: .constant(NavigationPath()))
    }
    .modelContainer(PreviewData.container)
}
