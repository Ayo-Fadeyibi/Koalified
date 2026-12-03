import SwiftUI

struct CourseDetailsFields: View {
    @Binding var code: String
    @Binding var name: String
    @FocusState private var focused: Field?

    private enum Field { case code, name }

    var body: some View {
        VStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Course code")
                    .boldSecondaryTextStyling()

                HStack(spacing: 10) {
                    TextField("e.g. CSSE1001", text: $code)
                        .focused($focused, equals: .code)
                        .textInputAutocapitalization(.characters)
                        .submitLabel(.next)
                        .onSubmit { focused = .name }

                    if !code.isEmpty {
                        ClearFieldButton(label: "Clear course code") { code = "" }
                    }
                }
                .textFieldStyling(isFocused: focused == .code)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Course name (optional)")
                    .boldSecondaryTextStyling()

                HStack(spacing: 10) {
                    TextField("Introduction to Software Engineering", text: $name)
                        .focused($focused, equals: .name)
                        .submitLabel(.done)
                        .onSubmit { focused = nil }

                    if !name.isEmpty {
                        ClearFieldButton(label: "Clear course name") { name = "" }
                    }
                }
                .textFieldStyling(isFocused: focused == .name)
            }
        }
    }
}
