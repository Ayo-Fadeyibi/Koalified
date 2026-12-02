//
//  WhatIfCard.swift
//  Koalified
//

import SwiftUI
import SwiftData


struct WhatIfCard: View {
    let course: Course
    
    @Binding var hypotheticalMarks: [PersistentIdentifier: Double]

    private func sliderValue(for assessment: AssessmentItem) -> Binding<Double> {
        Binding(
            get: { hypotheticalMarks[assessment.persistentModelID] ?? min(max(assessment.mark ?? 50, 0), 100) },
            set: { hypotheticalMarks[assessment.persistentModelID] = $0.rounded() }
        )
    }

    var body: some View {
        let assessments = course.assessments.filter { !$0.isPassFail }.sorted { $0.dueDate < $1.dueDate }

        PlainCard {
            CardHeading("WHAT IF")
            Text("Try different marks to see your weighted average.")
                .secondaryTextStyling()

            if assessments.isEmpty {
                Text("Add a graded assessment to try a scenario.")
                    .secondaryTextStyling()
            } else {
                ForEach(assessments) { assessment in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(alignment: .firstTextBaseline) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(assessment.title)
                                    .font(.fredoka(.body, .medium))
                                    .foregroundStyle(Color.textPrimary)
                                Text(assessment.weightLabel)
                                    .font(.fredoka(.caption, .medium))
                                    .foregroundStyle(Color.textSecondary)
                            }
                            Spacer(minLength: 12)
                            Text(sliderValue(for: assessment).wrappedValue / 100, format: .percent.precision(.fractionLength(0)))
                                .font(.fredoka(.body, .bold))
                                .foregroundStyle(Color.textPrimary)
                
                        }

                        Slider(value: sliderValue(for: assessment), in: 0...100) {
                            Text(assessment.title)
                        }
                        .tint(course.color.color)
                    }
                }
            }
        }
    }
}

// Shows the card for the first sample course (CSSE1001, which has marked and unmarked work).
private struct WhatIfCardPreview: View {
    @Query(sort: \Course.courseCode) private var courses: [Course]
    @State private var hypotheticalMarks: [PersistentIdentifier: Double] = [:]

    var body: some View {
        ScrollView {
            if let course = courses.first {
                WhatIfCard(course: course, hypotheticalMarks: $hypotheticalMarks)
                    .padding()
            }
        }
    }
}

#Preview {
    WhatIfCardPreview()
        .modelContainer(PreviewData.container)
}
