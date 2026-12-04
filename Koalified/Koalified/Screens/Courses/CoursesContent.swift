import SwiftUI
import SwiftData

// The Courses tab when courses exist: year and semester pickers, then a scrolling list of course cards that link to each course's detail.
struct CoursesContent: View {
    @Binding var path: NavigationPath

    // Animated so added or deleted courses ease in and out of the list
    @Query(animation: .snappy) private var courses: [Course]

    // The year and semester picked in the dropdowns; nil until `keepSelectionValid` runs.
    @State private var selectedYear: Int?
    @State private var selectedTerm: Term?

    /// Years that have at least one course, newest first.
    private var years: [Int] {
        Set(courses.map(\.year)).sorted(by: >)
    }

    /// Semesters with courses in `year`, latest first.
    private func terms(in year: Int?) -> [Term] {
        Set(courses.filter { $0.year == year }.map(\.term)).sorted { $0.sortOrder > $1.sortOrder }
    }

    // The courses in the picked year and semester.
    private var shownCourses: [Course] {
        courses.filter { $0.year == selectedYear && $0.term == selectedTerm }
    }

    // Starts on the newest semester that has courses. When the year changes, keeps the semester if that year
    // has it, otherwise takes its latest; also recovers after the picked courses are deleted.
    private func keepSelectionValid() {
        if selectedYear.map({ years.contains($0) }) != true { selectedYear = years.first }
        let available = terms(in: selectedYear)
        if selectedTerm.map({ available.contains($0) }) != true { selectedTerm = available.first }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 10) {
                // Only years and semesters that have courses, so every choice shows something.
                FloatingDropdown(options: years.map { Optional($0) },
                                 selection: $selectedYear) { year in
                    year.map { String($0) } ?? ""
                }

                FloatingDropdown(options: terms(in: selectedYear).map { Optional($0) },
                                 selection: $selectedTerm) { term in
                    term?.label ?? ""
                }
            }
            .padding(.bottom, 8)
            // A dropdown's zIndex only orders it among its own siblings, so the row
            // must sit above the list below it for the menu to float on top.
            .zIndex(1)

            ScrollView {
                // Folders have no shadow to separate them, so space them out here.
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(Array(shownCourses.enumerated()), id: \.element.id) { index, course in
                        CourseCard(course: course, onView: { path.append(course) })
                            .appearAnimation(order: index)
                    }
                    // Lets the last card scroll clear of the tab bar
                    Color.clear.frame(height: 140)
                }
            }.scrollIndicators(.hidden)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .onAppear(perform: keepSelectionValid)
        .onChange(of: selectedYear) { keepSelectionValid() }
        .onChange(of: courses.semesterChoices) { keepSelectionValid() }
    }
}


#Preview {
    CoursesView()
        .modelContainer(PreviewData.container)
}
