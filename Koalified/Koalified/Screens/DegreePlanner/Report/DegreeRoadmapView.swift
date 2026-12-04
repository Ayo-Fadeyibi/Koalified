//
//  DegreeRoadmapView.swift
//  Koalified
//

import SwiftUI
import SwiftData

/// Degree roadmap: a progress ring, then a timeline of semesters from the first to graduation.
/// Done and in-progress semesters come from the report (or the app's courses for the current one);
/// planned semesters from the courses added to the plan here.
struct DegreeRoadmapView: View {
    @Query private var courses: [Course]
    @Query(sort: \Report.importedAt, order: .reverse) private var reports: [Report]
    @Environment(\.modelContext) private var modelContext
    private let degree = DegreeSettings()
    private var totalUnits: Int { degree.totalUnits }

    @State private var showAdd = false
    /// Edit mode: planned courses get a remove button and the degree's size can be changed.
    @State private var isEditing = false

    private enum Status {
        case done, current, planned

        var title: LocalizedStringKey {
            switch self {
            case .done: "Done"
            case .current: "Current"
            case .planned: "Planned"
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
        /// The semester's GPA once it has results.
        var gpa: Double? = nil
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
                            status: $0.unitTotal > 0 ? .done : .current,
                            gpa: $0.unitTotal > 0 ? $0.gpa : nil)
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

            timeline

            if isEditing {
                Text(degree.plannedCourses.isEmpty
                     ? "Courses you add to the plan can be removed here."
                     : "Tap a planned course to remove it.")
                    .secondaryTextStyling()
            }
        } footer: {
            PlainPrimaryButton(title: "Add a course to the plan") { showAdd = true }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(isEditing ? "Done" : "Edit") {
                    withAnimation(.snappy) { isEditing.toggle() }
                }
                .font(.fredoka(.body, .semibold))
                .tint(Color.textPrimary)
            }
        }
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
        let fraction = totalUnits > 0 ? min(Double(done) / Double(totalUnits), 1) : 0

        return PlainCard(bgColor: Color.tintMint) {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(reports.first?.programName ?? String(localized: "Your degree"))
                        .font(.fredoka(.headline, .bold))
                    Text("\(done) of \(totalUnits) units done")
                        .font(.fredoka(.subheadline, .semibold))
                    if inProgressCount > 0 {
                        Text("\(inProgressCount) in progress")
                            .secondaryTextStyling()
                    }
                    if isEditing {
                        TotalUnitsMenu(title: "Change")
                            .padding(.top, 4)
                    }
                }
                Spacer(minLength: 0)

                ZStack {
                    Circle().stroke(Color.cardSurface, lineWidth: 7)
                    Circle()
                        .trim(from: 0, to: fraction)
                        .stroke(Color.greenDeep, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text(fraction, format: .percent.precision(.fractionLength(0)))
                        .font(.fredoka(.footnote, .bold))
                }
                .frame(width: 60, height: 60)
                .accessibilityHidden(true)
            }
            .foregroundStyle(Color.textPrimary)
        }
    }

    // MARK: - Timeline

    private var timeline: some View {
        let list = semesters

        return VStack(spacing: 0) {
            ForEach(Array(list.enumerated()), id: \.element.id) { index, semester in
                step(semester.status, lineBelow: semester.status == .done) {
                    semesterCard(semester)
                }
                .appearAnimation(order: index + 1)
            }

            step(nil, lineBelow: nil) {
                HStack(spacing: 8) {
                    Text("Graduation")
                        .font(.fredoka(.headline, .bold))
                    Spacer()
                    Text("\(max(totalUnits - (reports.first?.unitsDone ?? 0), 0)) units to go")
                        .secondaryTextStyling()
                }
                .foregroundStyle(Color.textPrimary)
                .padding(.vertical, 10)
            }
            .appearAnimation(order: list.count + 1)
        }
    }

    /// A node on the rail with its content beside it. A nil `status` is the finish flag; a nil
    /// `lineBelow` ends the rail, otherwise it's solid (true) for a finished stretch and dashed for the rest.
    private func step(_ status: Status?, lineBelow: Bool?, @ViewBuilder content: () -> some View) -> some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 0) {
                node(status)
                if let lineBelow {
                    RailLine()
                        .stroke(Color.inkBorder, style: StrokeStyle(lineWidth: 3, lineCap: .round,
                                                                    dash: lineBelow ? [] : [2, 8]))
                        .frame(width: 3)
                        .frame(maxHeight: .infinity)
                }
            }
            .frame(width: 36)

            content()
                .padding(.bottom, lineBelow == nil ? 0 : 14)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func node(_ status: Status?) -> some View {
        let symbol: String? = switch status {
        case .done: "checkmark"
        case .current: "book.fill"
        case .planned: nil
        case nil: "flag.checkered"
        }
        let fill: Color = switch status {
        case .done: .mintFill
        case .current: .tintAmber
        case .planned: .cardSurface
        case nil: .tintLavender
        }

        return ZStack {
            Circle().fill(fill)
            Circle().strokeBorder(Color.inkBorder,
                                  style: StrokeStyle(lineWidth: Layout.borderWidth, dash: status == .planned ? [4, 4] : []))
            if let symbol {
                Image(systemName: symbol)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color.textPrimary)
            }
        }
        .frame(width: 36, height: 36)
        .accessibilityHidden(true)
    }

    private func semesterCard(_ semester: RoadmapSemester) -> some View {
        PlainCard(bgColor: semester.status == .current ? Color.tintAmber : Color.cardSurface) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(verbatim: "\(semester.term.label), \(semester.year)")
                    .font(.fredoka(.headline, .bold))
                    .foregroundStyle(Color.textPrimary)
                Spacer(minLength: 4)
                if let gpa = semester.gpa {
                    DegreeChip(title: "GPA \(gpa.formatted(.number.precision(.fractionLength(2))))",
                               bgColor: Color.tintMint)
                } else {
                    DegreeChip(title: semester.status.title,
                               bgColor: semester.status == .current ? Color.cardSurface : Color.tintLavender)
                }
            }

            FlowLayout() {
                ForEach(semester.courseCodes, id: \.self) { code in
                    DegreeChip(title: "\(code)", bgColor: Color.cardSurface)
                }
                ForEach(semester.planned) { course in
                    if isEditing {
                        Button { remove(course) } label: {
                            HStack(spacing: 4) {
                                DegreeChip(title: "\(course.courseCode)", bgColor: Color.tintLavender)
                                Image(systemName: "minus.circle.fill")
                                    .font(.body)
                                    .foregroundStyle(Color.redFill)
                            }
                            .frame(minHeight: Layout.minTapTarget)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.pressable)
                        .accessibilityLabel(Text("Remove from plan"))
                        .accessibilityValue(Text(verbatim: course.courseCode))
                    } else {
                        DegreeChip(title: "\(course.courseCode)", bgColor: Color.tintLavender)
                            .accessibilityLabel(Text("\(course.courseCode), planned"))
                    }
                }
            }
        }
    }
}

/// A vertical line down the middle of its frame.
private struct RailLine: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        }
    }
}

#Preview {
    NavigationStack {
        DegreeRoadmapView()
    }
    .modelContainer(PreviewData.container)
}
