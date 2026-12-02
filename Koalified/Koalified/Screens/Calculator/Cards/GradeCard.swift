import SwiftUI
import SwiftData

/// The weighted average of the marks recorded for a course so far.
struct GradeCard: View {
    let course: Course
    var hypotheticalMarks: [PersistentIdentifier: Double] = [:]
    var showsProjection = false

    private var results: (score: Double, totalWeight: Double) {
        guard showsProjection else {
            return MarkCalculator.calculateTotalScore(course.assessments)
        }
        return MarkCalculator.calculateWhatIfScore(course.assessments, hypotheticalMarks: hypotheticalMarks)
    }

    private var average: Double? {
        let results = results
        return results.totalWeight > 0 ? results.score / results.totalWeight : nil
    }

    private var grade: Int? {
        guard let average else { return nil }
        // Allow for floating-point arithmetic at an exact grade boundary.
        return uqGradeCutoffs.last(where: { average >= $0.cutoff || abs(average - $0.cutoff) < 1e-10 })?.grade
    }

    var body: some View {
        let ink = course.color.onColor

        VStack(alignment: .leading, spacing: 20) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Group {
                        if showsProjection {
                            Text("\(course.courseCode) · What-if average")
                        } else {
                            Text("\(course.courseCode) · Current grade")
                        }
                    }
                    .font(.fredoka(.body, .bold))

                    if let title = course.title, !title.isEmpty {
                        Text(title)
                            .font(.fredoka(.subheadline, .medium))
                    }
                }

                Spacer(minLength: 8)

                if let grade {
                    Text("\(grade)")
                        .font(.fredoka(.subheadline, .bold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(ink.opacity(0.2), in: Capsule())
                        .overlay(Capsule().strokeBorder(ink.opacity(0.3), lineWidth: 1))
                }
            }

            if let average {
                Text(average / 100, format: .percent.precision(.fractionLength(1)))
                    .font(.fredoka(.largeTitle, .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            } else {
                Text("—")
                    .font(.fredoka(.largeTitle, .bold))
                    .accessibilityLabel("No marks recorded")
            }

            ViewThatFits(in: .horizontal) {
                HStack {
                    gradeDescription
                    Spacer(minLength: 12)
                    markedWeight
                }
                VStack(alignment: .leading, spacing: 4) {
                    gradeDescription
                    markedWeight
                }
            }
            .font(.fredoka(.subheadline, .medium))
            .opacity(0.9)
        }
        .foregroundStyle(ink)
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .ticketPiece(seam: .none, tear: 0, fill: course.color.color)
    }

    @ViewBuilder
    private var gradeDescription: some View {
        if let grade {
            Text("Grade \(grade)")
        } else {
            Text(showsProjection ? "No graded assessments yet" : "No marks recorded yet")
        }
    }

    private var markedWeight: some View {
        if showsProjection {
            Text("\(results.totalWeight, format: .percent.precision(.fractionLength(0...1))) course weight included")
        } else {
            Text("\(results.totalWeight, format: .percent.precision(.fractionLength(0...1))) course weight marked")
        }
    }
}

#Preview {
    GradeCard(course: Course(courseCode: "MATH1052", title: "Calculus II", term: .S1, year: 2026, color: .blue))
        .padding()
}
