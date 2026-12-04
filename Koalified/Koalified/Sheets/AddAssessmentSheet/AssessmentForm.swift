import SwiftUI

struct AssessmentForm: View {
    let currentCourse: Course?
    let currentSemesterCourses: [Course]
    @Binding var course: Course?
    @Binding var name: String
    @Binding var weight: Double?
    @Binding var dueDate: Date
    @Binding var isPassFail: Bool
    @Binding var hurdleExist: Bool
    @Binding var hurdlePercent: Int?
    /// Percent of the chosen course's grade still free for this assessment, or nil before a course is chosen.
    var availableWeight: Double? = nil

    @FocusState private var isNameFocused: Bool
    @FocusState private var isWeightFocused: Bool
    @FocusState private var isHurdleFocused: Bool

    private let fieldSpacing: CGFloat = 8
    private let sectionSpacing: CGFloat = 20

    var body: some View {
        VStack(alignment: .leading, spacing: sectionSpacing) {

            // Course
            if currentCourse == nil {
                VStack(alignment: .leading, spacing: fieldSpacing) {
                    Text("Course")
                        .boldSecondaryTextStyling()

                    FloatingDropdown(
                        options: [nil] + currentSemesterCourses.map { Optional($0) },
                        selection: $course
                    ) { selectedCourse in
                        selectedCourse?.courseCode
                            ?? (currentSemesterCourses.isEmpty
                                ? "No current courses"
                                : "Choose a course")
                    }
                    .disabled(currentSemesterCourses.isEmpty)
                }
                .zIndex(3)
            }

            // Name
            VStack(alignment: .leading, spacing: fieldSpacing) {
                Text("Name")
                    .boldSecondaryTextStyling()

                HStack(spacing: 10) {
                    TextField("e.g. Quiz 1", text: $name)
                        .focused($isNameFocused)
                        .submitLabel(.next)
                        .onSubmit {
                            isWeightFocused = true
                        }

                    if !name.isEmpty {
                        ClearFieldButton {
                            name = ""
                        }
                    }
                }
                .textFieldStyling(isFocused: isNameFocused)
            }

            // Grading
            VStack(alignment: .leading, spacing: fieldSpacing) {
                Text("Grading")
                    .boldSecondaryTextStyling()

                NeoSegmentedPicker(
                    options: ["Graded", "Pass/fail"],
                    selection: Binding(
                        get: { isPassFail ? "Pass/fail" : "Graded" },
                        set: { isPassFail = $0 == "Pass/fail" }
                    )
                )
            }

            // Weight and due date. Pass/fail work has no weight, so the due date takes the row.
            HStack(alignment: .top, spacing: 12) {

                if !isPassFail {
                    weightField
                        .transition(.opacity)
                }


                VStack(alignment: .leading, spacing: fieldSpacing) {
                    Text("Due date")
                        .boldSecondaryTextStyling()

                    PopoverDatePicker(selection: $dueDate)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            // MARK: - Hurdle
            // Passing is already the requirement for pass/fail work, so there's no hurdle to set.
            if isPassFail {
                Text("Doesn't count towards your grade. You just need to pass it.")
                    .font(.fredoka(.caption, .medium))
                    .foregroundStyle(Color.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .transition(.opacity)
            } else {
                hurdleSection
            }
        }
        .animation(.easeInOut(duration: 0.2), value: isPassFail)
    }

    private var weightField: some View {
        VStack(alignment: .leading, spacing: fieldSpacing) {
            Text("Weight (%)")
                .boldSecondaryTextStyling()

            HStack(spacing: 10) {
                TextField(
                    "e.g. 20",
                    value: $weight,
                    format: .number
                )
                .keyboardType(.decimalPad)
                .focused($isWeightFocused)

                if weight != nil {
                    ClearFieldButton {
                        weight = nil
                    }
                }
            }
            .textFieldStyling(isFocused: isWeightFocused)
            .numberPadFocus(isWeightFocused)

            weightHint
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var hurdleSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle(isOn: $hurdleExist.animation(.easeInOut(duration: 0.2))) {
                Text("Hurdle")
                    .boldSecondaryTextStyling()
            }

            if hurdleExist {
                VStack(alignment: .leading, spacing: fieldSpacing) {
                    Text("Minimum required (%)")
                        .boldSecondaryTextStyling()

                    HStack(spacing: 10) {
                        TextField(
                            "e.g. 50",
                            value: $hurdlePercent,
                            format: .number
                        )
                        .keyboardType(.numberPad)
                        .focused($isHurdleFocused)

                        if hurdlePercent != nil {
                            ClearFieldButton {
                                hurdlePercent = nil
                            }
                        }
                    }
                    .textFieldStyling(isFocused: isHurdleFocused)
                    .numberPadFocus(isHurdleFocused)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    /// "35% left" under the weight field, turning red once the typed weight goes past it.
    @ViewBuilder
    private var weightHint: some View {
        if let availableWeight {
            let isOver = (weight ?? 0) > availableWeight + 0.001
            Text(availableWeight == 0
                 ? "Course is at \(percentText(100))"
                 : "\(availableWeight / 100, format: .percent.precision(.fractionLength(0...2))) left")
                .font(.fredoka(.caption, .medium))
                .foregroundStyle(isOver || availableWeight == 0 ? Color.redFill : Color.textSecondary)
                .accessibilityLabel(availableWeight == 0
                    ? Text("This course's assessments already add up to 100 percent")
                    : Text("\(availableWeight / 100, format: .percent.precision(.fractionLength(0...2))) of the course left to assign"))
        }
    }
}
