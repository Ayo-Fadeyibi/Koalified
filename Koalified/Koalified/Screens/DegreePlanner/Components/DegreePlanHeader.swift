//
//  DegreePlanHeader.swift
//  Koalified
//

import SwiftUI
import SwiftData

/// Top of the degree plan: the close and goals buttons, with the title on its own line underneath.
struct DegreePlanHeader: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var courses: [Course]
    @Query private var semesterGoals: [SemesterGoal]
    @Query private var degreeGoals: [DegreeGoal]

    /// The goals button only shows once there's a goal to see.
    private var hasGoal: Bool {
        let current = courses.currentSemester
        return semesterGoals.goal(for: current) != nil
            || current.contains { $0.goal != nil }
            || !degreeGoals.isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            buttons

            // Same large title as the screens this one pushes.
            Text("Degree plan")
                .primaryTextStyling()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var buttons: some View {
        HStack(spacing: 10) {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.body.weight(.bold))
                    .foregroundStyle(Color.textPrimary)
                    .frame(width: 48, height: 48)
                    .headerGlass(Circle())
                    .contentShape(Circle())
            }
            .buttonStyle(.pressable)
            .accessibilityLabel(Text("Close"))

            Spacer()

            if hasGoal {
                NavigationLink(value: CoursesDestination.goals) {
                    GlassIconLabel(image: "target")
                        .overlay(alignment: .topTrailing) {
                            Circle()
                                .fill(Color.mintFill)
                                .overlay(Circle().strokeBorder(Color.inkBorder, lineWidth: 2))
                                .frame(width: 12, height: 12)
                        }
                }
                .buttonStyle(.pressable)
                .accessibilityLabel(Text("Your goals"))
            }
        }
    }
}

#Preview {
    NavigationStack {
        DegreePlanHeader()
            .padding()
    }
    .modelContainer(PreviewData.container)
}
