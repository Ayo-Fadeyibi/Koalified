//
//  WhatIfPlannerView.swift
//  Koalified
//

import SwiftUI
import SwiftData

/// What if…: slide to a grade for each course in the latest semester and see where the cumulative GPA would land.
struct WhatIfPlannerView: View {
    @Query private var courses: [Course]
    @Query(sort: \Report.importedAt, order: .reverse) private var reports: [Report]

    /// The grade being tried for each course, keyed by course code.
    @State private var grades: [String: Int] = [:]

    /// UQ courses are usually 2 units.
    private let unitsPerCourse = 2

    /// Every course enrolled in the latest semester.
    private var current: [Course] {
        courses.currentSemester.sorted { $0.courseCode < $1.courseCode }
    }

    /// The cumulative GPA with the tried grades. With a report, they're added to its results (replacing any
    /// result it already has for the same course); without one, this semester is all there is.
    private var projectedCGPA: Double {
        let report = reports.first
        var units = Double(report?.unitsDone ?? 0)
        var points = (report?.cgpa ?? 0) * units
        let counted = report?.semesters.completed ?? []

        for course in current {
            let existing = counted
                .first { $0.year == course.year && $0.semester == course.term }?
                .courseDetail.first { $0.courseCode == course.courseCode }
            if let existing, let old = existing.grade?.gpaPoints {
                points -= Double(old) * Double(existing.unit)
                units -= Double(existing.unit)
            }
            let size = Double(existing?.unit ?? unitsPerCourse)
            points += Double(grade(for: course)) * size
            units += size
        }
        return units > 0 ? points / units : 0
    }

    var body: some View {
        // The title and the GPA stay put; only the course sliders scroll.
        VStack(alignment: .leading, spacing: Layout.sectionSpacing) {
            Text("What if…")
                .primaryTextStyling()

            if current.isEmpty {
                DegreeInfoCard(title: "No courses this semester",
                               message: "Add your courses to try out results here.")
                Spacer()
            } else {
                cgpaCard(now: reports.first?.cgpa, projected: projectedCGPA)
                    .appearAnimation(order: 0)

                ScrollView {
                    VStack(alignment: .leading, spacing: Layout.sectionSpacing) {
                        Text("Slide to a grade for each course and see where your cumulative GPA would land.")
                            .secondaryTextStyling()

                        ForEach(Array(current.enumerated()), id: \.element.id) { index, course in
                            gradeCard(course).appearAnimation(order: index + 1)
                        }
                    }
                    // Lets the last card scroll clear of the tab bar
                    .padding(.bottom, 24)
                    // Keeps the cards' outer borders from being clipped by the scroll view.
                    .padding(.horizontal, 4)
                }
                .padding(.horizontal, -4)
                .scrollIndicators(.hidden)

            }
        }
        .mainContainerStyling()
        .onAppear(perform: loadGrades)
    }

    /// Starts each slider at the grade the average so far earns, or a 6 with no marks yet.
    private func loadGrades() {
        for course in current where grades[course.courseCode] == nil {
            grades[course.courseCode] = uqGrade(forPercent: course.averageSoFar ?? 75)
        }
    }

    private func grade(for course: Course) -> Int {
        grades[course.courseCode] ?? uqGrade(forPercent: course.averageSoFar ?? 75)
    }

    // MARK: - Cumulative GPA

    private func cgpaCard(now: Double?, projected: Double) -> some View {
        // Compared as shown (two decimals), so "+0.00" never appears.
        let change = now.map { ((projected * 100).rounded() - ($0 * 100).rounded()) / 100 }
        let twoPlaces = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(2))

        return PlainCard(bgColor: (change ?? 0) < 0 ? Color.tintAmber : Color.tintMint) {
            VStack(spacing: 6) {
                DegreeSectionLabel("Cumulative GPA")

                Text(projected, format: twoPlaces)
                    .font(.fredoka(size: 44, .bold))
                    .foregroundStyle(Color.textPrimary)
                    .monospacedDigit()
                    .contentTransition(.numericText(value: projected))

                if let now, let change {
                    HStack(spacing: 10) {
                        Group {
                            if change == 0 {
                                Text("No change")
                            } else {
                                Text(verbatim: (change > 0 ? "▲ +" : "▼ −") + abs(change).formatted(twoPlaces))
                            }
                        }
                        .font(.fredoka(.subheadline, .bold))
                        .foregroundStyle(Color.textPrimary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(Color.cardSurface, in: Capsule())
                        .overlay(Capsule().strokeBorder(Color.inkBorder, lineWidth: Layout.borderWidth))

                        Text("Now \(now.formatted(twoPlaces))")
                            .secondaryTextStyling()
                    }
                } else {
                    Text("Based on this semester only. Import your studies report to include past results.")
                        .secondaryTextStyling()
                }
            }
            .centredInCard()
            .animation(.snappy, value: projected)
            .accessibilityElement(children: .combine)
        }
    }

    // MARK: - Grade sliders

    private func gradeCard(_ course: Course) -> some View {
        let tried = grade(for: course)

        return PlainCard {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: course.courseCode)
                        .font(.fredoka(.body, .bold))
                        .foregroundStyle(Color.textPrimary)
                    if let title = course.title {
                        Text(verbatim: title)
                            .secondaryTextStyling()
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
                DegreeChip(title: "Grade \(tried)", bgColor: Color.gradeTint(tried))
            }

            GradeSlider(grade: Binding(get: { grade(for: course) },
                                       set: { grades[course.courseCode] = $0 }),
                        label: "Grade for \(course.courseCode)")

            HStack {
                ForEach(1...7, id: \.self) { value in
                    Text(verbatim: "\(value)")
                        .font(.fredoka(.caption, value == tried ? .bold : .medium))
                        .foregroundStyle(value == tried ? Color.textPrimary : Color.textSecondary)
                    if value < 7 { Spacer(minLength: 0) }
                }
            }
            .padding(.horizontal, 8)
            .accessibilityHidden(true)
        }
    }
}

#Preview {
    NavigationStack {
        WhatIfPlannerView()
    }
    .modelContainer(PreviewData.container)
}
