//
//  AssessmentsContentView.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 25/10/2026.
//

import SwiftUI
import SwiftData

/// The assessments card on the course detail screen: how much of the grade is set, the marked and
/// upcoming assessments, and a button to add another (until the weights reach 100%).
struct AssessmentsContentView: View {
    @Environment(\.modelContext) private var modelContext

    /// The assessment waiting on the delete confirmation, if any.
    @State private var deleting: AssessmentItem?

    let course: Course

    /// Called when the user taps "Add an assessment".
    let onAdd: () -> Void

    /// Called when the user taps "Add mark" on an upcoming assessment, or "Edit mark" on a marked one.
    let onAddMark: (AssessmentItem) -> Void

    /// Called when the user picks "Edit assessment" from a row's menu.
    let onEdit: (AssessmentItem) -> Void

    /// Assessments that already have a mark (or a pass/fail result), earliest due date first.
    private var marked: [AssessmentItem] {
        course.assessments.filter(\.hasResult).sorted { $0.dueDate < $1.dueDate }
    }
    /// Assessments still waiting for a mark or result, earliest due date first.
    private var upcoming: [AssessmentItem] {
        course.assessments.filter { !$0.hasResult }.sorted { $0.dueDate < $1.dueDate }
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var openAssessment: Bool

    /// - Parameter startsOpen: Whether the card begins expanded (handy for previews).
    init(course: Course, startsOpen: Bool = true, onAdd: @escaping () -> Void,
         onAddMark: @escaping (AssessmentItem) -> Void = { _ in },
         onEdit: @escaping (AssessmentItem) -> Void = { _ in }) {
        self.course = course
        self.onAdd = onAdd
        self.onAddMark = onAddMark
        self.onEdit = onEdit
        _openAssessment = State(initialValue: startsOpen)
    }

    /// Percent of the grade given to assessments so far.
    private var assignedWeight: Double { 100 - course.unassignedWeight() }

    /// Once the weights add up to 100% there's nothing left to give a new assessment.
    private var isFull: Bool { course.unassignedWeight() == 0 }

    var body: some View {
        PlainCard {
            CardSectionHeader(
                title: "Assessments",
                subtitle: course.assessments.isEmpty
                    ? nil
                    : Text("^[\(course.assessments.count) assessment](inflect: true)"),
                isExpanded: $openAssessment
            )

            if openAssessment {
                // No inner ScrollView: the course screen already scrolls, so the card just grows to fit.
                VStack(alignment: .leading, spacing: Layout.spaceL) {
                    if course.assessments.isEmpty {
                        emptyState
                    } else {
                        WeightMeter(assigned: assignedWeight)
                    }

                    if !marked.isEmpty {
                        group("Marked · \(marked.count)", items: marked) { item in
                            ResultBadge(item: item)
                        }
                    }

                    if !upcoming.isEmpty {
                        group("Upcoming · \(upcoming.count)", items: upcoming) { item in
                            PillButton(title: item.isPassFail ? "Add result" : "Add mark", color: Color.accent,
                                       horizontalPadding: 12, verticalPadding: 7, shadowOffset: 2) { onAddMark(item) }
                        }
                    }

                    if isFull {
                        fullNote
                    } else {
                        PrimaryButton(title: "Add an assessment") { onAdd() }
                    }
                }
                .transition(reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .top)))
            }
        }
        // Keeps the sliding content from drawing over the header or outside the card while it animates.
        .clipShape(RoundedRectangle(cornerRadius: Layout.radiusCard))
        // One dialog for the whole list, so it always deletes the row that asked.
        .confirmationDialog(
            "Delete \(deleting?.title ?? "")?",
            isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
            titleVisibility: .visible,
            presenting: deleting
        ) { item in
            Button("Delete", role: .destructive) { delete(item) }
            Button("Cancel", role: .cancel) { }
        } message: { item in
            Text(!item.hasResult ? "This can't be undone."
                 : item.isPassFail ? "Its result will be deleted too. This can't be undone."
                 : "Its mark will be deleted too. This can't be undone.")
        }
    }

    // MARK: - Pieces

    /// A small uppercase label over a run of rows separated by hairlines.
    private func group<Trailing: View>(_ title: LocalizedStringKey, items: [AssessmentItem],
                                       @ViewBuilder trailing: @escaping (AssessmentItem) -> Trailing) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(.fredoka(.caption, .bold))
                .textCase(.uppercase)
                .tracking(0.6)
                .foregroundStyle(Color.textSecondary)
                .padding(.bottom, Layout.spaceXS)
                .accessibilityAddTraits(.isHeader)

            ForEach(items) { item in
                if item.isLive {
                    AssessmentDetailRow(item: item) {
                        trailing(item)
                        rowMenu(for: item)
                    }
                    if item.id != items.last?.id {
                        Divider()
                    }
                }
            }
        }
    }

    private var emptyState: some View {
        HStack(alignment: .top, spacing: Layout.spaceM) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.title2)
                .foregroundStyle(Color.textSecondary)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("No assessments yet.")
                    .font(.fredoka(.subheadline, .semibold))
                    .foregroundStyle(Color.textPrimary)
                Text("Add each assessment's weight and due date to track your grade.")
                    .font(.fredoka(.footnote))
                    .foregroundStyle(Color.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// Takes the place of the add button once the weights reach 100%.
    private var fullNote: some View {
        Label {
            Text("Your assessments add up to 100%. Edit or delete one to add another.")
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: "checkmark.seal.fill")
                .foregroundStyle(Color.textPrimary)
        }
        .font(.fredoka(.footnote, .medium))
        .foregroundStyle(Color.textPrimary)
        .padding(Layout.spaceM)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.tintMint, in: RoundedRectangle(cornerRadius: Layout.radiusSmall))
    }

    /// The "more" button at the end of a row: edit the assessment, edit its mark, or delete it.
    private func rowMenu(for item: AssessmentItem) -> some View {
        Menu {
            // Menu icons follow the tint, not the button's role, and the app's tint is green,
            // so each item sets its own: dark for edits, red to match the Delete text.
            Button { onEdit(item) } label: {
                Label("Edit assessment", systemImage: "square.and.pencil")
            }
            .tint(Color.textPrimary)
            if item.hasResult {
                Button { onAddMark(item) } label: {
                    if item.isPassFail {
                        Label("Edit result", systemImage: "checkmark.circle")
                    } else {
                        Label("Edit mark", systemImage: "percent")
                    }
                }
                .tint(Color.textPrimary)
            }
            Divider()
            Button(role: .destructive) { deleting = item } label: {
                Label("Delete", systemImage: "trash")
            }
            .tint(.red)
        } label: {
            Image(systemName: "ellipsis")
                .font(.body.weight(.bold))
                .foregroundStyle(Color.textPrimary)
                .frame(width: Layout.minTapTarget, height: Layout.minTapTarget)
                .contentShape(Rectangle())
        }
        // Lets the 44-pt tap area run into the card's padding so the dots sit in line with the edge.
        .padding(.trailing, -12)
        .accessibilityLabel(Text("More options for \(item.title)"))
    }

    /// Deletes the assessment and refreshes reminders and widgets.
    private func delete(_ item: AssessmentItem) {
        modelContext.delete(item)
        try? modelContext.save()
        AppSync.dataChanged(in: modelContext)
    }
}

// MARK: - Row

/// One assessment: its title, weight and due date, with the caller's trailing controls.
/// Unmarked work that's overdue or due in the next three days is highlighted in red with an icon,
/// so imminent deadlines stand out without relying on colour alone.
private struct AssessmentDetailRow<Trailing: View>: View {
    let item: AssessmentItem
    @ViewBuilder let trailing: Trailing

    private var isOverdue: Bool {
        !item.hasResult && item.dueDate < Calendar.current.startOfDay(for: .now)
    }

    private var isDueSoon: Bool {
        guard !item.hasResult else { return false }
        if isOverdue { return true }
        let days = Calendar.current.dateComponents([.day], from: .now, to: item.dueDate).day ?? .max
        return days < 3
    }

    var body: some View {
        HStack(alignment: .center, spacing: Layout.spaceM) {
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(.fredoka(.subheadline, .semibold))
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(2)

                meta
                    .font(.fredoka(.caption, isDueSoon ? .semibold : .regular))
                    .foregroundStyle(isDueSoon ? Color.errorText : Color.textSecondary)
            }

            Spacer(minLength: Layout.spaceS)

            trailing
        }
        .padding(.vertical, Layout.spaceS)
    }

    private var meta: Text {
        let due = item.dueDate.formatted(.dateTime.day().month(.abbreviated))
        let details: Text
        if item.isPassFail {
            details = Text("Pass/fail · due \(due)")
        } else {
            let weight = (item.weight / 100).formatted(.percent.precision(.fractionLength(0...1)))
            details = Text("\(weight) of course · due \(due)")
        }
        guard isDueSoon else { return details }
        let icon = Image(systemName: isOverdue ? "exclamationmark.circle.fill" : "clock.fill")
        return Text("\(icon) \(details)")
    }
}

/// The mark or pass/fail result, on a tinted chip: mint for a pass, pink for a fail.
/// Text stays ink-coloured on both, so it keeps its contrast in light and dark mode.
private struct ResultBadge: View {
    let item: AssessmentItem

    private var isFail: Bool {
        item.isPassFail ? item.passed == false : (item.mark ?? 0) < 50
    }

    var body: some View {
        Text(verbatim: item.resultLabel ?? "")
            .font(.fredoka(.subheadline, .bold))
            .monospacedDigit()
            .foregroundStyle(Color.textPrimary)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(isFail ? Color.tintPink : Color.tintMint, in: Capsule())
            .overlay(Capsule().strokeBorder(Color.inkBorder, lineWidth: 1.5))
            .accessibilityLabel(item.isPassFail
                                ? Text(item.passed == true ? "Passed" : "Failed")
                                : Text("Mark \(item.resultLabel ?? "")"))
    }
}

/// How much of the final grade the course's assessments cover, as a labelled bar.
private struct WeightMeter: View {
    let assigned: Double

    private var fraction: Double { min(max(assigned / 100, 0), 1) }

    var body: some View {
        VStack(alignment: .leading, spacing: Layout.spaceXS + 2) {
            HStack {
                Text("Grade weighting set")
                Spacer()
                Text(fraction, format: .percent.precision(.fractionLength(0...1)))
                    .monospacedDigit()
                    .foregroundStyle(Color.textPrimary)
            }
            .font(.fredoka(.caption, .semibold))
            .foregroundStyle(Color.textSecondary)

            GeometryReader { geo in
                Capsule()
                    .fill(Color.screenBackground)
                    .overlay(alignment: .leading) {
                        Capsule()
                            .fill(Color.mintFill)
                            .frame(width: max(geo.size.width * fraction, fraction > 0 ? 8 : 0))
                    }
                    .overlay(Capsule().strokeBorder(Color.inkBorder, lineWidth: 1.5))
            }
            .frame(height: 10)
            .animation(.snappy, value: fraction)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Grade weighting set"))
        .accessibilityValue(Text(fraction, format: .percent.precision(.fractionLength(0...1))))
    }
}

#Preview {
    let course = try! PreviewData.container.mainContext
        .fetch(FetchDescriptor<Course>(predicate: #Predicate { $0.courseCode == "CSSE1001" }))
        .first!

    AssessmentsContentView(course: course, onAdd: {})
        .modelContainer(PreviewData.container)
        .mainContainerStyling()
}

#Preview("Empty") {
    // A course with no assessments, in the empty container.
    let course = Course(courseCode: "COMP3506", title: "Algorithms & Data Structures",
                        term: .S2, year: 2026, color: .violet)
    EmptyPreviewData.container.mainContext.insert(course)

    return AssessmentsContentView(course: course, startsOpen: true, onAdd: {})
        .modelContainer(EmptyPreviewData.container)
        .mainContainerStyling()
}
