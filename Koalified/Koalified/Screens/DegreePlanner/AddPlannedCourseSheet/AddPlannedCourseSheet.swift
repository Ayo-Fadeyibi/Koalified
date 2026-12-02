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
    @State private var error: LocalizedStringKey?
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
        VStack(alignment: .leading, spacing: 16) {
            Text("Add to plan")
                .primaryTextStyling()

            FormField("Course code") {
                TextField("e.g. CSSE1001", text: $code)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .focused($codeFocused)
                    .submitLabel(.done)
                    .onSubmit(add)
            }

            FormField("Semester") {
                Picker("Semester", selection: $term) {
                    ForEach(Term.allCases, id: \.self) { term in
                        Text(term.label).tag(term)
                    }
                }
                .pickerStyle(.menu)
                .tint(Color.textPrimary)
            }

            FormField("Year") {
                Stepper(value: $year, in: 2000...2100) {
                    Text(String(year))
                }
            }

            if let error {
                Text(error)
                    .font(.fredoka(.subheadline))
                    .foregroundStyle(Color.errorText)
            }

            Spacer(minLength: 0)

            PlainPrimaryButton(title: "Add to plan", action: add)
                .padding(.bottom, 16)
        }
        .padding(.top, 24)
        .padding(.horizontal, Layout.screenPadding)
        .presentationDetents([.medium])
        .onAppear { codeFocused = true }
    }

    private func add() {
        let code = cleanedCode
        guard code.wholeMatch(of: /[A-Z]{4}\d{4}[A-Z]?/) != nil else {
            error = "Enter a course code like CSSE1001."
            return
        }
        guard !degree.plannedCourses.contains(where: { $0.courseCode == code && $0.term == term && $0.year == year }) else {
            error = "\(code) is already planned for \(term.label) \(String(year))."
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
