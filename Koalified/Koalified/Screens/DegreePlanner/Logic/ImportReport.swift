//
//  ImportReport.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 28/11/2026.
//

import PDFKit
import SwiftData
import Foundation
import Observation
import SwiftUI   // LocalizedStringKey for errorMessage

/// Which screen the flow should show after a report has been read.
enum ImportReportLoadOutcome {
    case ready           // `semesters` and `cgpa` are filled in
    case failed          // `errorMessage` says why
}

/// Reads a studies report (PDF, text file or pasted text), holds what was found,
/// and saves it as a `Report`.
@MainActor
@Observable
final class ImportReport {
    private(set) var programName: String?
    private(set) var cgpa: Double?
    private(set) var semesters: [SemesterData] = []
    /// A `LocalizedStringKey` so the messages are added to the string catalog and translated.
    var errorMessage: LocalizedStringKey?
    /// The report the mySI-net web view just downloaded, shown on the "Report found" screen.
    var downloadedFile: URL?

    /// Every course found, across all semesters.
    var courseCount: Int { semesters.reduce(0) { $0 + $1.courseDetail.count } }
    /// Units completed across all semesters.
    var unitsDone: Int { semesters.reduce(0) { $0 + $1.unitTotal } }

    // MARK: - Loading

    /// Reads the picked file and says which screen comes next.
    func loadReport(_ url: URL) async -> ImportReportLoadOutcome {
        errorMessage = nil
        guard let text = await Self.readText(from: url) else {
            errorMessage = "Couldn't read that file."
            return .failed
        }
        return process(text)
    }

    // MARK: - Reading text

    /// Reads the file's text off the main thread, since pulling text out of a long PDF can take a moment.
    @concurrent
    private nonisolated static func readText(from url: URL) async -> String? {
        // Files from the picker need security-scoped access; the mySI-net download sits in the app's
        // own temporary folder and has none, so only stop access if it was actually started.
        let isScoped = url.startAccessingSecurityScopedResource()
        defer { if isScoped { url.stopAccessingSecurityScopedResource() } }

        return extractText(from: url) ?? (try? String(contentsOf: url, encoding: .utf8))
    }

    /// Pulls the text out of a PDF file, or `nil` if it has none (e.g. a scanned image).
    private nonisolated static func extractText(from url: URL) -> String? {
        guard let document = PDFDocument(url: url) else { return nil }
        var text = ""
        for index in 0..<document.pageCount {
            text += document.page(at: index)?.string ?? ""
            text += "\n"
        }
        return text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : text
    }

    // MARK: - Parsing

    /// Parses report text into the properties above.
    private func process(_ text: String) -> ImportReportLoadOutcome {
        do {
            let report = try StudiesReportParser.parse(text)
            programName = report.programName
            cgpa = report.cgpa
            semesters = report.semesters
            return .ready
        } catch {
            errorMessage = "Couldn't find any semesters in that report."
            return .failed
        }
    }

    // MARK: - Saving

    /// Saves what was found as a `Report`, replacing any earlier import.
    func save(in context: ModelContext) {
        guard let programName, let cgpa else { return }
        try? context.delete(model: Report.self)
        context.insert(Report(programName: programName, cgpa: cgpa, semesters: semesters))
        try? context.save()
    }

    /// Clears everything so the flow can start again.
    func reset() {
        programName = nil
        cgpa = nil
        semesters = []
        errorMessage = nil
        downloadedFile = nil
    }
}
