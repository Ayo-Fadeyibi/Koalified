//
//  ReportFoundView.swift
//  Koalified
//

import SwiftUI
import UniformTypeIdentifiers

/// Report found: shows the file picked up from mySI-net while it's read, then moves on to Review results.
struct ReportFoundView: View {
    @Environment(ImportReport.self) private var report
    @Binding var path: NavigationPath

    @State private var progress = 0.0
    @State private var isDone = false
    @State private var showPicker = false

    private var file: URL? { report.downloadedFile }

    private var fileDetail: String {
        guard let file,
              let size = try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize else { return "" }
        let kb = Measurement(value: Double(size), unit: UnitInformationStorage.bytes)
            .formatted(.byteCount(style: .file))
        return String(localized: "\(kb) · downloaded just now")
    }

    var body: some View {
        DegreeScreen(title: "Report found") {
            Text("We grabbed the file you just downloaded. Reading it on this phone now.")
                .secondaryTextStyling()
                .appearAnimation(order: 0)

            fileCard.appearAnimation(order: 1)
            readingCard.appearAnimation(order: 2)

            DegreeInfoCard(title: "Wrong file?",
                           message: "Choose a different report and we will read that one instead.")
                .appearAnimation(order: 3)

            SecondaryButton(title: "Choose a different file") { showPicker = true }
                .appearAnimation(order: 4)
        }
        .fileImporter(isPresented: $showPicker, allowedContentTypes: [.pdf, .text]) { picked in
            if case .success(let url) = picked {
                report.downloadedFile = url
                Task { await read() }
            }
        }
        .task { await read() }
    }

    // MARK: - File

    private var fileCard: some View {
        PlainCard {
            HStack(spacing: 12) {
                Text("PDF")
                    .font(.fredoka(.caption, .semibold))
                    .foregroundStyle(Color.textPrimary)
                    .frame(width: 44, height: 52)
                    .background(Color.tintMint, in: RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color.inkBorder, lineWidth: 2))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text(file?.lastPathComponent ?? "")
                        .font(.fredoka(.callout, .semibold))
                        .foregroundStyle(Color.textPrimary)
                    Text(fileDetail)
                        .font(.fredoka(.caption))
                        .foregroundStyle(Color.textSecondary)
                }
            }
        }
    }

    // MARK: - Reading

    private var readingCard: some View {
        PlainCard {
            DegreeSectionLabel("Reading on this phone")
            DegreeProgressBar(progress: progress)

            if let error = report.errorMessage {
                Text(error)
                    .font(.fredoka(.subheadline))
                    .foregroundStyle(Color.errorText)
            } else {
                step("Found \(report.semesters.completed.count) semesters", done: isDone)
                step("Found \(report.courseCount) courses", done: isDone)
                step("Checking grades", done: isDone)
            }
        }
    }

    private func step(_ title: LocalizedStringKey, done: Bool) -> some View {
        HStack(spacing: 8) {
            Text(done ? "✓" : "…")
                .font(.fredoka(.subheadline, .semibold))
                .foregroundStyle(done ? Color.greenDeep : Color.textSecondary)
                .accessibilityHidden(true)
            Text(title)
                .font(.fredoka(.subheadline))
                .foregroundStyle(Color.textPrimary)
        }
        .accessibilityElement(children: .combine)
    }

    /// Reads the file, fills the progress bar, then opens Review results.
    private func read() async {
        guard let file else { return }
        isDone = false
        progress = 0
        withAnimation(.easeOut(duration: 0.4)) { progress = 0.6 }
        let outcome = await report.loadReport(file)
        guard outcome == .ready else {
            withAnimation { progress = 0 }
            return
        }
        withAnimation(.easeOut(duration: 0.4)) { progress = 1 }
        isDone = true
        // A short pause so the ticks can be seen before moving on.
        try? await Task.sleep(for: .seconds(0.8))
        path.append(CoursesDestination.reviewReport)
    }
}
