//
//  FoundAssessmentsView.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 28/11/2026.
//

import SwiftUI
import SwiftData

/// "Found assessments": what was read from the course profile, so the student can untick, fix or fill in
/// rows before they're saved. Tapping a row opens it in the assessment form.
struct FoundAssessmentsView: View {
    let course: Course
    @Binding var drafts: [AssessmentDraft]
    let onAdd: () -> Void

    /// The row open in the edit sheet.
    @State private var editing: EditTarget?

    private struct EditTarget: Identifiable { let id: AssessmentDraft.ID }

    private var included: [AssessmentDraft] { drafts.filter(\.isIncluded) }
    private var includedWeight: Double { included.reduce(0) { $0 + $1.countedWeight } }
    private var available: Double { course.unassignedWeight() }
    private var isOverWeight: Bool { includedWeight > available + 0.001 }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
           headerSection

            ScrollView {
                VStack(spacing: 8) {
                    ForEach($drafts) { $draft in
                        row($draft)
                    }
                }
                .padding(.bottom, 4)
            }
            .scrollIndicators(.hidden)

            PrimaryButton(title: "Add Assessments", action: onAdd)
                .disabled(included.isEmpty)
                .opacity(included.isEmpty ? 0.5 : 1)
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: editing != nil) { _, isShown in isShown }
        .sheet(item: $editing) { target in
            if let index = drafts.firstIndex(where: { $0.id == target.id }) {
                DraftEditSheet(
                    draft: $drafts[index],
                    course: course,
                    // Weight left for this row once the other ticked rows are counted
                    availableWeight: max(available - included.filter { $0.id != target.id }.reduce(0) { $0 + $1.countedWeight }, 0)
                )
                .sheetBorder()
            }
        }
    }
    
    private var headerSection: some View {
            VStack(alignment: .leading, spacing: 12) {
                Text("Found \(plural(drafts.count, "assessment")) for \(course.courseCode). Untick any to skip, or tap a row to edit.")
                    .secondaryTextStyling()
                    .fixedSize(horizontal: false, vertical: true)

                weightCard
            }
        }

        private var weightCard: some View {
            let percent = FloatingPointFormatStyle<Double>.Percent.percent.precision(.fractionLength(0...2))
            let progress = available > 0 ? min(includedWeight / available, 1.0) : (includedWeight > 0 ? 1.0 : 0.0)

            return VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline) {
                    HStack(spacing: 4) {
                        Text("Selected:")
                            .font(.fredoka(.caption, .medium))
                            .foregroundStyle(Color.textSecondary)
                        Text(includedWeight / 100, format: percent)
                            .font(.fredoka(.subheadline, .bold))
                            .foregroundStyle(isOverWeight ? Color.redFill : Color.textPrimary)
                    }

                    Spacer()

                    Text("\(available / 100, format: percent) available")
                        .font(.fredoka(.caption, .bold))
                        .foregroundStyle(isOverWeight ? Color.redFill : Color.textSecondary)
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.screenBackground)
                        Capsule()
                            .fill(isOverWeight ? Color.redFill : Color.accent)
                            .frame(width: geo.size.width * progress)
                            .animation(.snappy(duration: 0.25), value: progress)
                            .animation(.snappy(duration: 0.25), value: isOverWeight)
                    }
                }
                .frame(height: 6)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(Color.cardSurface)
            .plainStyling()
        }

    /// "Adds up to 60% · 100% left in CSSE1001", red once the ticked rows go past what's left.
    private var weightSummary: some View {
        let isOver = includedWeight > available + 0.001
        let percent = FloatingPointFormatStyle<Double>.Percent.percent.precision(.fractionLength(0...2))
        return Text("Adds up to \(includedWeight / 100, format: percent) · \(available / 100, format: percent) left in \(course.courseCode)")
            .font(.fredoka(.caption, .bold))
            .foregroundStyle(isOver ? Color.redFill : Color.textSecondary)
    }

    private func row(_ draft: Binding<AssessmentDraft>) -> some View {
        let item = draft.wrappedValue
        return HStack(alignment: .top, spacing: 12) {
            Button {
                withAnimation(.snappy(duration: 0.2)) { draft.wrappedValue.isIncluded.toggle() }
            } label: {
                // No empty-circle icon in Icons.xcassets, so the unticked state uses the SF Symbol.
                Group {
                    if item.isIncluded {
                        Image("circle-check")
                            .renderingMode(.template)
                            .resizable()
                    } else {
                        Image(systemName: "circle")
                            .resizable()
                    }
                }
                .scaledToFit()
                .frame(width: 24, height: 24)
                .foregroundStyle(item.isIncluded ? Color.accent : Color.textSecondary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(item.isIncluded ? Text("Included") : Text("Not included"))
            .accessibilityHint(Text("Double tap to change whether \(item.name) is added"))

            Button {
                editing = EditTarget(id: item.id)
            } label: {
                HStack(alignment: .top) {
                    details(item)
                    Spacer(minLength: 8)
                    Image("square-pen")
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 20, height: 20)
                        .foregroundStyle(Color.textSecondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(Text("Double tap to edit"))
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(item.isIncluded ? Color.tintMint : Color.cardSurface)
        .plainStyling()
        .opacity(item.isIncluded ? 1 : 0.7)
    }

    private func details(_ item: AssessmentDraft) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(item.name.isEmpty ? "Untitled" : item.name)
                .font(.fredoka(.body, .bold))
                .foregroundStyle(Color.textPrimary)
                .multilineTextAlignment(.leading)

            if !item.category.isEmpty {
                Text(item.category)
                    .font(.fredoka(.caption))
                    .foregroundStyle(Color.textSecondary)
            }

            Text(summary(item))
                .font(.fredoka(.subheadline, .medium))
                .foregroundStyle(Color.textPrimary)

            // Week labels and notes can't become a date on their own, so show what the profile says.
            if item.dueDate == nil, !item.dueText.isEmpty {
                Text(item.dueText)
                    .font(.fredoka(.caption))
                    .foregroundStyle(Color.textSecondary)
                    .multilineTextAlignment(.leading)
            }

            HStack(spacing: 6) {
                if item.hasHurdle {
                    StatusTag(text: "Hurdle", color: Color.accent)
                }
                if item.alreadyAdded {
                    StatusTag(text: "Already added", color: Color.textSecondary)
                }
                if item.isIncluded, let problem = item.problem {
                    StatusTag(text: problem, color: Color.redFill)
                }
            }
        }
    }

    /// "20% · Due 16 Aug 2024", or "Pass/fail · Due 16 Aug 2024".
    private func summary(_ item: AssessmentDraft) -> String {
        let weight = item.isPassFail ? "Pass/fail" : item.weight.map { ($0 / 100).formatted(.percent.precision(.fractionLength(0...2))) } ?? "No weight"
        let due = item.dueDate.map { "Due \($0.formatted(date: .abbreviated, time: .omitted))" } ?? "No due date"
        return "\(weight) · \(due)"
    }
}

/// Edits one found assessment with the same form used to add one by hand.
/// Changes only reach the draft on Save, so Cancel leaves it as it was.
private struct DraftEditSheet: View {
    @Binding var draft: AssessmentDraft
    let course: Course
    let availableWeight: Double

    @Environment(\.dismiss) private var dismiss

    @State private var formCourse: Course?
    @State private var name: String
    @State private var weight: Double?
    @State private var dueDate: Date
    @State private var isPassFail: Bool
    @State private var hurdleExist: Bool
    @State private var hurdlePercent: Int?

    @State private var showError = false
    @State private var errorMessage = ""

    init(draft: Binding<AssessmentDraft>, course: Course, availableWeight: Double) {
        _draft = draft
        self.course = course
        self.availableWeight = availableWeight
        let value = draft.wrappedValue
        _name = State(initialValue: value.name)
        _weight = State(initialValue: value.weight)
        _dueDate = State(initialValue: value.dueDate ?? Date())
        _isPassFail = State(initialValue: value.isPassFail)
        _hurdleExist = State(initialValue: value.hurdle)
        _hurdlePercent = State(initialValue: value.hurdlePercent)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Edit assessment")
                    .font(.fredoka(.title2, .bold))
                    .foregroundStyle(Color.textPrimary)
                Spacer()
                TextButton(title: "Cancel") { dismiss() }
            }
            .padding(.bottom, 28)

            AssessmentForm(
                currentCourse: course,
                currentSemesterCourses: [],
                course: $formCourse,
                name: $name,
                weight: $weight,
                dueDate: $dueDate,
                isPassFail: $isPassFail,
                hurdleExist: $hurdleExist,
                hurdlePercent: $hurdlePercent,
                availableWeight: availableWeight
            )

            // What the course profile says, for rows given as a week or a note
            if !draft.dueText.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Course profile says")
                        .boldSecondaryTextStyling()
                    Text(draft.dueText)
                        .font(.fredoka(.subheadline))
                        .foregroundStyle(Color.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.top, 20)
            }

            Spacer(minLength: 24)

            PrimaryButton(title: "Save", action: save)
        }
        .padding(Layout.screenPadding)
        .PopUp(
            isPresented: $showError,
            message: LocalizedStringKey(errorMessage),
            image: "circle-x",
            colour: Color.redFill,
            feedback: .error
        )
    }

    private func fail(_ message: String) {
        errorMessage = message
        showError = true
    }

    private func save() {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty else {
            fail("Give the assessment a name.")
            return
        }
        if !isPassFail {
            guard let weight, weight > 0, weight <= 100 else {
                fail("Weight must be greater than 0 and at most 100.")
                return
            }
        }
        let hasHurdle = hurdleExist && !isPassFail
        if hasHurdle {
            guard let hurdlePercent, hurdlePercent > 0, hurdlePercent <= 100 else {
                fail("Hurdle must be greater than 0 and at most 100.")
                return
            }
        }

        draft.name = cleanName
        draft.weight = isPassFail ? nil : weight
        draft.isPassFail = isPassFail
        draft.dueDate = dueDate
        draft.hurdle = hasHurdle
        draft.hurdlePercent = hasHurdle ? hurdlePercent : nil
        // Fixing a row means it's wanted
        draft.isIncluded = true
        dismiss()
    }
}

#Preview {
    @Previewable @State var drafts: [AssessmentDraft] = {
        let course = Course(courseCode: "CSSE1001", term: .S2, year: 2026, color: CourseColor.allCases[0])
        let json = #"""
        [
          {"assessment_category": "Quiz", "assessment_task": "Weekly quizzes", "assessment_weighting": {"type": "percentage", "percent": 10, "raw_text": "10%"},
           "assessment_due_date": [{"kind": "week_label", "extracted": "Week 2 - 12", "raw_text": "Week 2 - 12"}], "assessment_hurdle": false},
          {"assessment_category": "Project", "assessment_task": "Assignment 1", "assessment_weighting": {"type": "percentage", "percent": 25, "raw_text": "25%"},
           "assessment_due_date": [{"kind": "datetime", "extracted": "29/08/2026 3:00 pm", "raw_text": "29/08/2026 3:00 pm"}], "assessment_hurdle": false},
          {"assessment_category": "Examination", "assessment_task": "Final exam", "assessment_weighting": {"type": "percentage", "percent": 50, "raw_text": "50%"},
           "assessment_due_date": [{"kind": "week_label", "extracted": "End of Semester Exam Period", "raw_text": "End of Semester Exam Period"}], "assessment_hurdle": true},
          {"assessment_category": "Participation/ Activity", "assessment_task": "Lab safety induction", "assessment_weighting": {"type": "pass_fail", "percent": null, "raw_text": "Pass/Fail"},
           "assessment_due_date": [{"kind": "date", "extracted": "4/08/2026", "raw_text": "4/08/2026"}], "assessment_hurdle": true},
          {"assessment_category": "Tutorial/ Problem Solving Set", "assessment_task": "Practice sheets", "assessment_weighting": {"type": "formative", "percent": null, "raw_text": "Formative"},
           "assessment_due_date": [{"kind": "note", "extracted": null, "raw_text": "See Blackboard"}], "assessment_hurdle": false}
        ]
        """#
        let scraped = try! JSONDecoder().decode([ScrapedAssessment].self, from: Data(json.utf8))
        return scraped.map { AssessmentDraft($0, course: course) }
    }()

    FoundAssessmentsView(
        course: Course(courseCode: "CSSE1001", term: .S2, year: 2026, color: CourseColor.allCases[0]),
        drafts: $drafts,
        onAdd: {}
    )
    .padding(Layout.screenPadding)
    .background(Color.screenBackground)
    .modelContainer(PreviewData.container)
}
