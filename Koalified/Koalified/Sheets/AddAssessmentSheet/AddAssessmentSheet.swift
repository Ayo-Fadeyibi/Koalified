
import SwiftUI
import SwiftData

/// Sheet for adding an assessment to a course, or editing an existing one when `assessment` is passed in.
struct AddAssessmentSheet: View {
    
    let onAdded: () -> Void
    
    var currentCourse: Course?

    /// The assessment being edited, or nil when adding a new one.
    var assessment: AssessmentItem?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @Query private var courses: [Course]

    @State private var course: Course?
    @State private var name = ""
    @State private var weight: Double?
    @State private var dueDate = Date()
    @State private var isPassFail = false
    @State private var hurdleExist = false
    @State private var hurdlePercent: Int?

    @State private var showError = false
    @State private var showCourseAdded = false
    @State private var errorMessage = ""
    
    @State private var openAddCourseSheet = false
    @State private var openImportSheet = false

    /// Shows the course profile web view that reads the assessment table.
    @State private var openCourseProfile = false
    /// Assessments read from the course profile, waiting to be checked. Non-nil shows the found screen.
    @State private var drafts: [AssessmentDraft]?
    @State private var showAssessmentsAdded = false
    @State private var addedCount = 0

    /// Pre-fills the fields from `assessment` when editing.
    init(onAdded: @escaping () -> Void, currentCourse: Course? = nil, assessment: AssessmentItem? = nil) {
        self.onAdded = onAdded
        self.currentCourse = currentCourse
        self.assessment = assessment
        _course = State(initialValue: assessment?.course)
        _name = State(initialValue: assessment?.title ?? "")
        _weight = State(initialValue: assessment?.weight)
        _dueDate = State(initialValue: assessment?.dueDate ?? Date())
        _isPassFail = State(initialValue: assessment?.isPassFail ?? false)
        _hurdleExist = State(initialValue: assessment?.hurdle ?? false)
        _hurdlePercent = State(initialValue: assessment?.hurdlePercent)
    }

    private var currentSemesterCourses: [Course] { courses.currentSemester }

    /// The course the assessments go to: the one the sheet was opened from, or the one picked in the form.
    private var selectedCourse: Course? { currentCourse ?? course }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {

            // MARK: - Header
            HStack {
                Text(drafts != nil ? "Found assessments" : assessment == nil ? "Add an assessment" : "Edit assessment")
                    .font(.fredoka(.title2, .bold))
                    .foregroundStyle(Color.textPrimary)

                Spacer()

                TextButton(title: "Cancel") {
                    dismiss()
                }
            }
            .padding(.bottom, 28)

            // MARK: - Form
            // `Binding($drafts)` unwraps the optional binding, and is nil until assessments are found.
            if let selectedCourse, let draftsBinding = Binding($drafts) {

                FoundAssessmentsView(
                    course: selectedCourse,
                    drafts: draftsBinding,
                    onAdd: addFound
                )

            } else if courses.isEmpty && currentCourse == nil {
                
                EmptyStateView(
                            title1: "No courses yet",
                            message1: "Add your courses to track marks and see what you need. Importing your timetable adds them for you.",
                            primaryTitle1: "Add a course",
                            primaryAction1: {openAddCourseSheet = true},
                            secondaryTitle: "Import timetable",
                            secondaryAction: { openImportSheet = true }
                        ).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                

            } else {
                
                AssessmentForm(
                    currentCourse: currentCourse,
                    currentSemesterCourses: currentSemesterCourses,
                    course: $course,
                    name: $name,
                    weight: $weight,
                    dueDate: $dueDate,
                    isPassFail: $isPassFail,
                    hurdleExist: $hurdleExist,
                    hurdlePercent: $hurdlePercent,
                    availableWeight: (currentCourse ?? course)?.unassignedWeight(excluding: assessment)
                )
                
            }

            if drafts == nil {
                Spacer(minLength: 24)

                // Bulk import only makes sense when adding, not when editing one assessment
                if assessment == nil, !courses.isEmpty || currentCourse != nil {
                    courseProfileCard
                        .padding(.bottom, 16)
                }
            }

            // MARK: - Save
            if drafts == nil, !courses.isEmpty || currentCourse != nil {
                PrimaryButton(
                    title: assessment == nil ? "Save assessment" : "Save",
                    action: save
                )
            }
        }
        .padding(Layout.screenPadding)
        .PopUp(
            isPresented: $showError,
            message: LocalizedStringKey(errorMessage),
            image: "circle-x",
            colour: Color.redFill,
            feedback: .error
        )
        .PopUp(
            isPresented: $showCourseAdded,
            message: "Course added successfully",
            image: "circle-check",
            colour: Color.mintFill,
            feedback: .success
        )
        .sheet(isPresented: $openImportSheet) {
            ImportLinkSheet()
                .sheetBorder()
        }
        .sheet(isPresented: $openAddCourseSheet) {
            AddCourseSheet(onSaved: {showCourseAdded = true})
                .sheetBorder()
        }
        .sheet(isPresented: $openCourseProfile) {
            if let selectedCourse {
                AssessmentSheet(
                    courseCode: selectedCourse.courseCode,
                    onAssessments: { found in
                        openCourseProfile = false
                        withAnimation(.snappy(duration: 0.25)) {
                            drafts = found.map { AssessmentDraft($0, course: selectedCourse) }
                        }
                    },
                    onDone: { openCourseProfile = false }
                )
            }
        }
        .PopUp(
            isPresented: $showAssessmentsAdded,
            message: LocalizedStringKey("\(plural(addedCount, "assessment")) added to \(selectedCourse?.courseCode ?? "your course")"),
            image: "circle-check",
            colour: Color.mintFill,
            feedback: .success
        )
        // The sheet's work is done once the confirmation is closed.
        .onChange(of: showAssessmentsAdded) { wasShowing, isShowing in
            if wasShowing && !isShowing { dismiss() }
        }
    }

    // MARK: - Course profile

    /// Offers to read the assessments from the UQ course profile, with a note on what Koalified looks at.
    private var courseProfileCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            SecondaryButton(
                title: "Get them from the course profile",
                message: "Open the UQ course profile and we'll find every assessment."
            ) {
                guard selectedCourse != nil else {
                    fail("Choose a course first.")
                    return
                }
                openCourseProfile = true
            }

            // No lock in Icons.xcassets, so this uses the SF Symbol.
            Text("Only the assessment table is read. Nothing you browse is stored or shared.")
                .font(.fredoka(.caption, .medium))
                .foregroundStyle(Color.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// Saves the ticked found assessments, after checking each is complete and they fit in the course.
    private func addFound() {
        guard let selectedCourse, let drafts else { return }
        let chosen = drafts.filter(\.isIncluded)

        if let incomplete = chosen.first(where: { $0.problem != nil }), let problem = incomplete.problem {
            fail("\(incomplete.name.isEmpty ? "An assessment" : incomplete.name): \(problem.lowercased()). Tap it to fill it in.")
            return
        }

        let total = chosen.reduce(0) { $0 + $1.countedWeight }
        let available = selectedCourse.unassignedWeight()
        guard total <= available + 0.001 else {
            let left = (available / 100).formatted(.percent.precision(.fractionLength(0...2)))
            fail("There's \(left) weight left for \(selectedCourse.courseCode) to assign. Untick some or lower their weights.")
            return
        }

        for draft in chosen {
            guard let dueDate = draft.dueDate else { continue }
            context.insert(
                AssessmentItem(
                    title: draft.name.trimmingCharacters(in: .whitespacesAndNewlines),
                    weight: draft.isPassFail ? 0 : draft.weight ?? 0,
                    dueDate: dueDate,
                    course: selectedCourse,
                    hurdle: draft.hasHurdle,
                    hurdlePercent: draft.hasHurdle ? draft.hurdlePercent : nil,
                    isPassFail: draft.isPassFail
                )
            )
        }

        Task {
            _ = await NotificationScheduler.requestPermission()
            AppSync.dataChanged(in: context)
        }

        addedCount = chosen.count
        withAnimation(.snappy(duration: 0.2)) { showAssessmentsAdded = true }
    }

    // MARK: - Validation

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

        guard let selectedCourse = currentCourse ?? course else {
            fail("Choose a course.")
            return
        }

        // Pass/fail work has no weight, so it never uses up any of the course's 100%.
        let weight: Double
        if isPassFail {
            weight = 0
        } else {
            guard let typed = self.weight, typed > 0, typed <= 100 else {
                fail("Weight must be greater than 0 and at most 100.")
                return
            }
            weight = typed
        }

        // A course's assessments can't add up to more than 100% of the grade.
        let available = selectedCourse.unassignedWeight(excluding: assessment)
        guard weight <= available + 0.001 else {
            if available == 0 {
                fail("\(selectedCourse.courseCode)'s assessments already add up to 100%. Edit or delete one to free up weight.")
            } else {
                let left = (available / 100).formatted(.percent.precision(.fractionLength(0...2)))
                fail("Only \(left) of \(selectedCourse.courseCode) is left to assign. Lower the weight to \(left) or less.")
            }
            return
        }

        // Passing is the requirement for pass/fail work, so it has no hurdle.
        let hasHurdle = hurdleExist && !isPassFail
        if hasHurdle {
            guard let hurdlePercent,
                  hurdlePercent > 0,
                  hurdlePercent <= 100 else {
                fail("Hurdle must be greater than 0 and at most 100.")
                return
            }
        }

        if let assessment {
            assessment.title = cleanName
            assessment.weight = weight
            assessment.dueDate = dueDate
            assessment.course = selectedCourse
            assessment.hurdle = hasHurdle
            assessment.hurdlePercent = hasHurdle ? hurdlePercent : nil
            if assessment.isPassFail != isPassFail {
                // A mark and a pass/fail result can't both apply, so switching clears the old result.
                assessment.mark = nil
                assessment.markScore = nil
                assessment.markOutOf = nil
                assessment.passed = nil
            }
            assessment.isPassFail = isPassFail
        } else {
            context.insert(
                AssessmentItem(
                    title: cleanName,
                    weight: weight,
                    dueDate: dueDate,
                    course: selectedCourse,
                    hurdle: hasHurdle,
                    hurdlePercent: hasHurdle ? hurdlePercent : nil,
                    isPassFail: isPassFail
                )
            )
        }

        Task {
            _ = await NotificationScheduler.requestPermission()
            AppSync.dataChanged(in: context)
        }

        onAdded()
        dismiss()
    }
}

#Preview {
    AddAssessmentSheet(onAdded: {})
        .modelContainer(PreviewData.container)
}
