//
//  AddPlannedCourseSheet.swift
//  Koalified
//

import SwiftUI
import SwiftData

/// Adds a course to the degree plan for a future semester. Opened from the degree roadmap.
struct AddPlannedCourseSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    private let degree = DegreeSettings()

    @State private var code = ""
    @State private var term: Term
    @State private var year: Int
    @State private var showError = false
    @State private var errorMessage = ""
    @FocusState private var codeFocused: Bool

    /// Starts on the given semester, usually the one after the latest on the roadmap.
    init(term: Term, year: Int) {
        _term = State(initialValue: term)
        _year = State(initialValue: year)
    }

    /// "csse 1001" → "CSSE1001".
    private var cleanedCode: String {
        code.uppercased().filter { !$0.isWhitespace }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Layout.screenPadding) {
            Text("Add to plan")
                .foregroundStyle(Color.textPrimary)
                .font(.fredoka(.largeTitle, .bold))

            Text("Add a course you want to take in a future semester.")
                .foregroundStyle(.textSecondary)
                .font(.fredoka(.subheadline))

            codeField
            TermYearFields(term: $term, year: $year)

            Spacer()

            PlainPrimaryButton(title: "Add to plan", action: add)
        }
        .padding(.top)
        .padding(.horizontal, Layout.screenPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .PopUp(isPresented: $showError, message: LocalizedStringKey(errorMessage), image: "circle-x",
               colour: Color.redFill, feedback: .error)
        .onAppear { codeFocused = true }
    }

    private var codeField: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Course code")
                .boldSecondaryTextStyling()

            HStack(spacing: 10) {
                TextField("e.g. CSSE1001", text: $code)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .focused($codeFocused)
                    .submitLabel(.done)
                    .onSubmit { codeFocused = false }

                if !code.isEmpty {
                    ClearFieldButton(label: "Clear course code") { code = "" }
                }
            }
            .textFieldStyling(isFocused: codeFocused)
        }
    }

    private func fail(_ message: String) {
        errorMessage = message
        showError = true
    }

    private func add() {
        let code = cleanedCode
        guard code.wholeMatch(of: /[A-Z]{4}\d{4}[A-Z]?/) != nil else {
            fail(String(localized: "Enter a course code like CSSE1001."))
            return
        }
        guard !degree.plannedCourses.contains(where: { $0.courseCode == code && $0.term == term && $0.year == year }) else {
            fail(String(localized: "\(code) is already planned for \(term.label) \(String(year))."))
            return
        }
        let course = PlannedCourse(courseCode: code, term: term, year: year)
        modelContext.insert(course)
        course.plan = degree.plan
        try? modelContext.save()
        dismiss()
    }
}

#Preview {
    Color.screenBackground
        .sheet(isPresented: .constant(true)) {
            AddPlannedCourseSheet(term: .S1, year: 2027)
                .sheetBorder()
        }
        .modelContainer(EmptyPreviewData.container)
}
