//
//  DegreeRoadmapView.swift
//  Koalified
//

import SwiftUI
import SwiftData

/// Degree roadmap: the program's progress, then each year's semesters with their courses.
/// Done and in-progress semesters come from the report (or the app's courses for the current one);
/// planned semesters from the courses added to the plan here.
struct DegreeRoadmapView: View {
    @Query private var courses: [Course]
    @Query(sort: \Report.importedAt, order: .reverse) private var reports: [Report]
    @Environment(\.modelContext) private var modelContext
    private let degree = DegreeSettings()
    private var totalUnits: Int { degree.totalUnits }

    @State private var showAdd = false

    private enum Status {
        case done, current, planned

        var title: LocalizedStringKey {
            switch self {
            case .done: "Done"
            case .current: "Current"
            case .planned: "Planned"
            }
        }

        var colour: Color {
            switch self {
            case .done: Color.tintAmber
            case .current: Color.mintFill
            case .planned: Color.tintLavender
            }
        }
    }

    /// One semester on the roadmap. `planned` holds the courses added to the plan, which can be removed.
    private struct RoadmapSemester: Identifiable {
        let term: Term
        let year: Int
        var courseCodes: [String]
        var planned: [PlannedCourse] = []
        let status: Status
        var id: String { "\(year)-\(term.rawValue)" }
    }

    private var current: [Course] { courses.currentSemester }

    /// Courses in progress: the report's current semester, or the app's courses if the report hasn't got one.
    private var inProgressCount: Int {
        semesters.first { $0.status == .current }?.courseCodes.count ?? 0
    }

    /// Every semester on the roadmap, oldest first.
    private var semesters: [RoadmapSemester] {
        var list = (reports.first?.semesters.withCourses ?? []).map {
            RoadmapSemester(term: $0.semester, year: $0.year,
                            courseCodes: $0.courseDetail.map(\.courseCode),
                            status: $0.unitTotal > 0 ? .done : .current)
        }
        if let first = current.first, !list.contains(where: { $0.term == first.term && $0.year == first.year }) {
            list.append(RoadmapSemester(term: first.term, year: first.year,
                                        courseCodes: current.map(\.courseCode), status: .current))
        }
        for course in degree.plannedCourses {
            if let index = list.firstIndex(where: { $0.term == course.term && $0.year == course.year }) {
                list[index].planned.append(course)
            } else {
                list.append(RoadmapSemester(term: course.term, year: course.year,
                                            courseCodes: [], planned: [course], status: .planned))
            }
        }
        return list.sorted { $0.year == $1.year ? $0.term.sortOrder < $1.term.sortOrder : $0.year < $1.year }
    }

    /// Semesters grouped by calendar year, oldest first.
    private var years: [(index: Int, semesters: [RoadmapSemester])] {
        let grouped = Dictionary(grouping: semesters, by: \.year)
        return grouped.keys.sorted().enumerated().map { index, year in
            (index + 1, grouped[year, default: []])
        }
    }

    /// The semester after the latest one on the roadmap, offered first when adding a course.
    private var nextSemester: (term: Term, year: Int) {
        guard let last = semesters.last else {
            return (.S1, Calendar.current.component(.year, from: .now))
        }
        switch last.term {
        case .S1: return (.S2, last.year)
        case .S2, .S3: return (.S1, last.year + 1)
        }
    }

    var body: some View {
        DegreeScreen(title: "Degree roadmap") {
            programCard.appearAnimation(order: 0)

            ForEach(years, id: \.index) { year in
                yearCard(year.index, semesters: year.semesters)
                    .appearAnimation(order: year.index)
            }

            if !degree.plannedCourses.isEmpty {
                Text("Touch and hold a planned course to remove it.")
                    .secondaryTextStyling()
            }
        } footer: {
            PlainPrimaryButton(title: "Add a course to the plan") { showAdd = true }
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: showAdd) { _, isShown in isShown }
        .sheet(isPresented: $showAdd) {
            AddPlannedCourseSheet(term: nextSemester.term, year: nextSemester.year)
                .sheetBorder()
        }
    }

    private func remove(_ course: PlannedCourse) {
        withAnimation(.snappy) {
            modelContext.delete(course)
            try? modelContext.save()
        }
    }

    // MARK: - Program

    private var programCard: some View {
        let done = reports.first?.unitsDone ?? 0
        return PlainCard {
            VStack(spacing: 10) {
                Text(reports.first?.programName ?? String(localized: "Your degree"))
                    .font(.fredoka(.callout, .semibold))
                    .foregroundStyle(Color.textPrimary)

                HStack {
                    Text("\(done) of \(totalUnits) units done")
                        .font(.fredoka(.footnote, .semibold))
                        .foregroundStyle(Color.textPrimary)
                    Spacer()
                    if inProgressCount > 0 {
                        Text("\(inProgressCount) in progress")
                            .font(.fredoka(.footnote))
                            .foregroundStyle(Color.textSecondary)
                    }
                }
                DegreeProgressBar(progress: totalUnits > 0 ? Double(done) / Double(totalUnits) : 0)
            }
            .centredInCard()
        }
    }

    // MARK: - Year

    private func yearCard(_ index: Int, semesters: [RoadmapSemester]) -> some View {
        PlainCard {
            DegreeSectionLabel("Year \(index)")

            ForEach(semesters) { semester in
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Text(semester.term.label)
                            .font(.fredoka(.subheadline, .semibold))
                            .foregroundStyle(Color.textPrimary)
                        Spacer()
                        DegreeChip(title: semester.status.title, bgColor: semester.status.colour)
                            .textCase(.uppercase)
                    }

                    FlowLayout() {
                        ForEach(semester.courseCodes, id: \.self) { code in
                            DegreeChip(title: "\(code)", bgColor: Color.cardSurface)
                        }
                        ForEach(semester.planned) { course in
                            DegreeChip(title: "\(course.courseCode)", bgColor: Color.tintLavender)
                                .contextMenu {
                                    Button("Remove from plan", systemImage: "trash", role: .destructive) {
                                        remove(course)
                                    }
                                }
                                .accessibilityLabel(Text("\(course.courseCode), planned"))
                                .accessibilityAction(named: Text("Remove from plan")) { remove(course) }
                        }
                    }
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        DegreeRoadmapView()
    }
    .modelContainer(PreviewData.container)
}
