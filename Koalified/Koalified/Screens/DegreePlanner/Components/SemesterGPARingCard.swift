//
//  SemesterGPARingCard.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 2/12/2026.
//

import SwiftUI
import SwiftData

/// "GPA ring" card: pick a semester to see its GPA in the middle, one ring per course filled to its grade
/// out of 7, and a legend with each course's units and grade. Courses without a GPA grade (e.g. Pass)
/// are listed but get no ring.
struct SemesterGPARingCard: View {
    let semesters: [SemesterData]

    @State private var selectedID: String?

    /// The picked semester, or the latest one.
    private var semester: SemesterData? {
        semesters.first { $0.id == selectedID } ?? semesters.last
    }

    var body: some View {
        PlainCard {
            HStack(alignment: .firstTextBaseline) {
                DegreeSectionLabel("GPA ring")
                Spacer()
                if let semester {
                    Text("\(semester.unitTotal) units")
                        .font(.fredoka(.caption, .semibold))
                        .foregroundStyle(Color.textSecondary)
                }
            }

            semesterPicker

            if let semester {
                let ringed = semester.courseDetail.filter { $0.grade?.gpaPoints != nil }

                RingStack(rings: ringed.map { course in
                    .init(id: course.courseCode, fraction: (course.grade?.gpaPoints ?? 0) / 7,
                          colour: colour(for: course, in: ringed))
                }) {
                    VStack(spacing: 0) {
                        Text(semester.gpa, format: .number.precision(.fractionLength(2)))
                            .font(.fredoka(.largeTitle, .bold))
                            .foregroundStyle(Color.textPrimary)
                            .monospacedDigit()
                        Text("OF 7 GPA")
                            .font(.fredoka(.caption2, .semibold))
                            .kerning(0.5)
                            .foregroundStyle(Color.textSecondary)
                    }
                }
                // Redraws the rings, and their fill animation, when the semester changes.
                .id(semester.id)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text("\(semester.semester.label) \(String(semester.year)) GPA \(semester.gpa.formatted(.number.precision(.fractionLength(2))))"))

                legend(semester, ringed: ringed)
            }
        }
    }

    // MARK: - Picker

    private var semesterPicker: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(semesters) { item in
                        PlainPillButton(title: "\(shortLabel(item))",
                                        bgColor: item.id == semester?.id ? Color.mintFill : Color.cardSurface,
                                        horizontalPadding: 12, verticalPadding: 6) {
                            withAnimation(.snappy) { selectedID = item.id }
                        }
                        .id(item.id)
                        .accessibilityLabel(Text("\(item.semester.label) \(String(item.year))"))
                        .accessibilityAddTraits(item.id == semester?.id ? .isSelected : [])
                    }
                }
                .padding(.vertical, 2)
            }
            // Start scrolled to the latest semester, which is the one shown.
            .onAppear { proxy.scrollTo(semesters.last?.id, anchor: .trailing) }
        }
        .sensoryFeedback(.selection, trigger: selectedID)
    }

    /// "S1 '24", "Sum '25".
    private func shortLabel(_ semester: SemesterData) -> String {
        let term = semester.semester == .S3 ? String(localized: "Sum") : semester.semester.rawValue
        return "\(term) '\(String(semester.year).suffix(2))"
    }

    // MARK: - Legend

    private func legend(_ semester: SemesterData, ringed: [CourseMark]) -> some View {
        Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 10) {
            ForEach(semester.courseDetail) { course in
                let hasRing = ringed.contains { $0.courseCode == course.courseCode }
                GridRow {
                    HStack(spacing: 8) {
                        Circle()
                            .fill(hasRing ? colour(for: course, in: ringed) : Color.clear)
                            .overlay(Circle().strokeBorder(Color.inkBorder, lineWidth: hasRing ? 0 : 1.5))
                            .frame(width: 12, height: 12)
                        VStack(alignment: .leading, spacing: 0) {
                            Text(course.courseCode)
                                .font(.fredoka(.body, .semibold))
                            if let title = course.courseTitle {
                                Text(title)
                                    .font(.fredoka(.caption))
                                    .foregroundStyle(Color.textSecondary)
                                    .lineLimit(1)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Text("\(course.unit) units")
                        .font(.fredoka(.subheadline))
                        .foregroundStyle(Color.textSecondary)
                        .gridColumnAlignment(.trailing)

                    DegreeChip(title: "\(course.rawGrade)",
                               bgColor: course.grade?.gpaPoints.map { Color.gradeTint(Int($0)) } ?? Color.cardSurface)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .foregroundStyle(Color.textPrimary)
    }

    private func colour(for course: CourseMark, in ringed: [CourseMark]) -> Color {
        let palette = CourseColor.selectable
        let index = ringed.firstIndex { $0.courseCode == course.courseCode } ?? 0
        return palette[index % palette.count].color
    }
}

/// Loads the sample report for the preview; a `@Query` in the preview body itself runs before
/// `.modelContainer` is applied and finds nothing.
private struct RingCardPreview: View {
    @Query private var reports: [Report]

    var body: some View {
        if let report = reports.first {
            SemesterGPARingCard(semesters: report.semesters.completed)
                .padding()
        }
    }
}

#Preview {
    RingCardPreview()
        .modelContainer(PreviewData.container)
}
