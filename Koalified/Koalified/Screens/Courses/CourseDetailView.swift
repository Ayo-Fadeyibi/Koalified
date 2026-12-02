import SwiftUI
import SwiftData

/// Detail screen for one course: its code and title, then either an empty state or its assessments.
/// Offers sheets to add an assessment and (via the Edit button) to edit the course.
struct CourseDetailView: View {
    
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    @State private var showDeleteConfirm = false
    
    let course: Course
    @State private var showAddAssessment = false
    @State private var showEditCourse = false
    @State private var showAddClass = false
    
    @State var onAddedAssessment = false
    @State var onAddedAClass = false
    @State var onEditCourse = false

    /// The assessment whose mark is being entered in the add-mark pop-up, if any.
    @State private var markingItem: AssessmentItem?
    @State private var onAddedMark = false
    /// Whether the open pop-up is changing a mark that already existed, for the success message.
    @State private var isEditingMark = false
    /// The assessment in the pop-up is pass/fail, so the confirmation talks about a result, not a mark.
    @State private var isMarkingPassFail = false

    /// The assessment open in the edit sheet, if any.
    @State private var editingAssessment: AssessmentItem?
    @State private var onEditedAssessment = false

    /// Becomes true once the big course code has scrolled under the navigation bar.
    @State private var headerScrolledAway = false

    var body: some View {
        // One scrolling column: the header scrolls with the cards instead of pinning ~150 pt of the screen,
        // and the padding sits inside the scroll view so card borders and shadows are never clipped.
        ScrollView {
            VStack(alignment: .leading, spacing: Layout.spaceL) {
                header
                    .padding(.bottom, Layout.spaceXS)
                CourseGraph(course: course)
                AssessmentsContentView(course: course,
                                       onAdd: { showAddAssessment = true },
                                       onAddMark: openMarkPopup,
                                       onEdit: { editingAssessment = $0 })
                ClassContentView(course: course, onAdd: { showAddClass = true })
            }
            .padding(.horizontal, Layout.screenPadding)
            .padding(.top, Layout.spaceS)
            .padding(.bottom, Layout.spaceXL)
        }
        .scrollIndicators(.hidden)
        .onScrollGeometryChange(for: Bool.self) { geo in
            // About half the large code's height: hand over before it's hidden under the bar.
            geo.contentOffset.y + geo.contentInsets.top > 24
        } action: { _, isAway in
            withAnimation(.easeInOut(duration: 0.2)) { headerScrolledAway = isAway }
        }
        .background(Color.screenBackground)
        .toolbar(.visible, for: .navigationBar)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // The course code moves into the bar once its large version scrolls off.
            ToolbarItem(placement: .principal) {
                Text(course.courseCode)
                    .font(.fredoka(.headline, .bold))
                    .foregroundStyle(Color.textPrimary)
                    .opacity(headerScrolledAway ? 1 : 0)
                    .accessibilityHidden(!headerScrolledAway)
            }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: showAddAssessment)
        .sheet(isPresented: $showAddAssessment) {
            AddAssessmentSheet(onAdded: {onAddedAssessment = true}, currentCourse: course)
                .sheetBorder()

        }
        .sensoryFeedback(.impact(weight: .medium), trigger: editingAssessment != nil) { _, isShown in isShown }
        .sheet(item: $editingAssessment) { item in
            AddAssessmentSheet(onAdded: { onEditedAssessment = true }, currentCourse: course, assessment: item)
                .sheetBorder()
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: showAddClass) { _, isShown in isShown }
        .sheet(isPresented: $showAddClass) {
            AddClassSheet(onAdded: {onAddedAClass = true})
                .sheetBorder()
            
        }
        .PopUp(isPresented: $onAddedAssessment, message: "Assessment Added successfully", image: "circle-check", colour: Color.mintFill, feedback: .success)
        .PopUp(isPresented: $onEditedAssessment, message: "Assessment updated successfully", image: "circle-check", colour: Color.mintFill, feedback: .success)
        .PopUp(isPresented: $onAddedAClass, message: "Class Added successfully", image: "circle-check", colour: Color.mintFill, feedback: .success)
        .PopUp(isPresented: $onEditCourse, message: "Course edited successfully", image: "circle-check", colour: Color.mintFill, feedback: .success)
        .addMarkPopup(item: $markingItem, onSaved: { onAddedMark = true })
        .PopUp(isPresented: $onAddedMark, message: isMarkingPassFail
                    ? (isEditingMark ? "Result updated successfully" : "Result added successfully")
                    : (isEditingMark ? "Mark updated successfully" : "Mark added successfully"), image: "circle-check", colour: Color.mintFill, feedback: .success)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    showDeleteConfirm = true
                } label: {
                    Image("trash")
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 24, height: 24)
                        .foregroundStyle(Color.redFill)
                }
                .accessibilityLabel("Delete course")

                Button {
                    showEditCourse = true
                } label: {
                    Image("square-pen")
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 24, height: 24)
                        .foregroundStyle(Color.textPrimary)
                }
                .accessibilityLabel("Edit course")
            }
        }
        .confirmationDialog("Delete \(course.courseCode)?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                
                let toDelete = course          // keep a reference
                    dismiss()                      // leave the screen first
                    DispatchQueue.main.async {     // delete on the next tick, once it's gone
                        modelContext.delete(toDelete)
                        try? modelContext.save()
                        AppSync.dataChanged(in: modelContext)
                    }

            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("This also deletes its \(course.sessions.count) classes and \(course.assessments.count) assessments, including any marks you've entered. This can't be undone.")
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: showEditCourse) { _, isShown in isShown }
        .sheet(isPresented: $showEditCourse) {
            AddCourseSheet(course: course, onSaved: {onEditCourse = true})
                .sheetBorder()
        }
    }
    
    /// Opens the add-mark pop-up for `item`, noting whether it already had a mark.
    private func openMarkPopup(for item: AssessmentItem) {
        isEditingMark = item.hasResult
        isMarkingPassFail = item.isPassFail
        markingItem = item
    }

    /// Course code as a large title, the course name underneath, then a semester chip in the course's colour.
    private var header: some View {
        VStack(alignment: .leading, spacing: Layout.spaceS) {
            VStack(alignment: .leading, spacing: Layout.spaceXS) {
                Text(course.courseCode)
                    .font(.fredoka(.largeTitle, .bold))
                    .foregroundStyle(Color.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                if let title = course.title {
                    Text(title)
                        .font(.fredoka(.body, .semibold))
                        .foregroundStyle(Color.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Label {
                Text(course.semesterLabel)
            } icon: {
                Circle()
                    .fill(course.color.color)
                    .overlay(Circle().strokeBorder(Color.textPrimary, lineWidth: 1.5))
                    .frame(width: 12, height: 12)
            }
            .labelStyle(.titleAndIcon)
            .font(.fredoka(.footnote, .semibold))
            .foregroundStyle(Color.textSecondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Color.cardSurface, in: Capsule())
            .overlay(Capsule().strokeBorder(Color.textSecondary.opacity(0.35), lineWidth: 1))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview("With assessments") {
    let course = try! PreviewData.container.mainContext
        .fetch(FetchDescriptor<Course>(predicate: #Predicate { $0.courseCode == "CSSE1001" }))
        .first!
    NavigationStack { CourseDetailView(course: course) }
        .modelContainer(PreviewData.container)
}

#Preview("No assessments") {
    let course = try! PreviewData.container.mainContext
        .fetch(FetchDescriptor<Course>(predicate: #Predicate { $0.courseCode == "MATH1051" }))
        .first!
    NavigationStack { CourseDetailView(course: course) }
        .modelContainer(PreviewData.container)
}
