//
//  ImportReportView.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 28/11/2026.
//

import SwiftUI
import UniformTypeIdentifiers

/// Import studies report, pushed from Degree plan: sign in to mySI-net, or pick a PDF or text file.
struct ImportReportView: View {
    @Environment(ImportReport.self) private var report
    @Binding var path: NavigationPath

    @State private var showPicker = false
    /// True while a picked file is being read.
    @State private var isReading = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Import report")
                .primaryTextStyling()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Sign in to mySI-net inside Koalified and we'll pick up your studies report for you.")
                        .secondaryTextStyling()
                        .appearAnimation(order: 0)

                    howItWorksCard.appearAnimation(order: 1)
                    
                    SecondaryButton(title: "Sign in to mySI-net") {
                        path.append(CoursesDestination.mySINet)
                    }
                    .appearAnimation(order: 2)
                    
                    //passwordCard.appearAnimation(order: 3)
                    

                    manualOptions.appearAnimation(order: 4)
                }
                .padding(.bottom, 24)
            }
            .scrollIndicators(.hidden)
        }
        .mainContainerStyling()
        .fileImporter(isPresented: $showPicker,
                      allowedContentTypes: [.pdf, .text]) { picked in
            guard case .success(let url) = picked else { return }
            Task {
                isReading = true
                let outcome = await report.loadReport(url)
                isReading = false
                if outcome == .ready {
                    path.append(CoursesDestination.reviewReport)
                }
            }
        }
        .loadingOverlay(isPresented: isReading, message: "Reading your report…")
    }

    // MARK: - How it works

    private var howItWorksCard: some View {
        PlainCard {
            sectionLabel("How it works")

            StepRow(number: 1, text: "Sign in to mySI-net here in the app")
            StepRow(number: 2, text: "Tap Download studies report")
            StepRow(number: 3, text: "Koalified picks up the file automatically")
        }
    }

    // MARK: - Password

    private var passwordCard: some View {
        PlainCard(bgColor: Color.tintAmber) {
            Text("Your password stays with UQ")
                .font(.fredoka(.title3, .bold))
                .foregroundStyle(Color.textPrimary)

            Text("Koalified never sees or stores your login. Only the downloaded report is read, on this phone.")
                .secondaryTextStyling()
        }
    }

    // MARK: - Manual

    private var manualOptions: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Prefer to do it yourself?")
                .font(.fredoka(.caption, .semibold))
                .textCase(.uppercase)
                .kerning(0.5)
                .foregroundStyle(Color.textSecondary)

            SecondaryButton(title: "Choose a PDF or a Text from Files", action: {showPicker = true})

            if let error = report.errorMessage {
                Text(error)
                    .font(.fredoka(.subheadline))
                    .foregroundStyle(Color.errorText)
            }

        }
    }

    /// Small all-caps heading at the top of a card, e.g. "HOW IT WORKS".
    private func sectionLabel(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .font(.fredoka(.caption, .semibold))
            .textCase(.uppercase)
            .kerning(0.5)
            .foregroundStyle(Color.textPrimary)
    }
}

/// A numbered step: the number in a mint circle with the instruction beside it.
private struct StepRow: View {
    let number: Int
    let text: LocalizedStringKey

    var body: some View {
        HStack(spacing: 12) {
            Text(number, format: .number)
                .font(.fredoka(.footnote, .bold))
                .foregroundStyle(Color.textPrimary)
                .frame(width: 30, height: 30)
                .background(Color.tintMint, in: Circle())
                .overlay(Circle().strokeBorder(Color.inkBorder, lineWidth: 2))

            Text(text)
                .font(.fredoka(.body))
                .foregroundStyle(Color.textPrimary)
        }
        .accessibilityElement(children: .combine)
    }
}



#Preview {
    NavigationStack {
        ImportReportView(path: .constant(NavigationPath()))
    }
    .environment(ImportReport())
}
