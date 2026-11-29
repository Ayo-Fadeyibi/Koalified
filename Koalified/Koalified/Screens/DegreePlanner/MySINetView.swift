//
//  MySINetView.swift
//  Koalified
//

import SwiftUI
import WebKit

/// Owns the mySI-net web view for as long as the student is signing in and downloading their report.
/// Like `TimetableWebSession`, it outlives the view so switching to Okta Verify doesn't restart the login.
@MainActor
final class ReportWebSession {
    private(set) static var current: ReportWebSession?

    static let startURL = URL(string: "https://portal.my.uq.edu.au/#/dashboard")!

    let webView: WKWebView
    let coordinator = ReportWebView.Coordinator()

    private init() {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.preferences.javaScriptCanOpenWindowsAutomatically = true
        // UQ's old sign-in page blocks the keyboard on text fields; reuse the timetable sign-in fix.
        config.userContentController.addUserScript(
            WKUserScript(source: TimetableWebView.Coordinator.nativeFieldTaps, injectionTime: .atDocumentEnd, forMainFrameOnly: true)
        )

        webView = WKWebView(frame: .zero, configuration: config)
        webView.uiDelegate = coordinator
        webView.navigationDelegate = coordinator
        webView.load(URLRequest(url: Self.startURL))
    }

    /// The session in progress, or a new one that starts at mySI-net.
    static func resume() -> ReportWebSession {
        if let current { return current }
        let session = ReportWebSession()
        current = session
        return session
    }

    /// Throws the web view away. The next `resume` starts again at mySI-net.
    static func end() {
        current?.webView.removeFromSuperview()
        current = nil
    }
}

/// Shows the session's mySI-net web view and reports page changes and the downloaded report.
struct ReportWebView: UIViewControllerRepresentable {
    let onPage: (URL?) -> Void
    let onReport: (URL) -> Void

    func makeCoordinator() -> Coordinator { ReportWebSession.resume().coordinator }

    func makeUIViewController(context: Context) -> TimetableWebView.WebContainerViewController {
        context.coordinator.onPage = onPage
        context.coordinator.onReport = onReport
        return TimetableWebView.WebContainerViewController(webView: ReportWebSession.resume().webView)
    }

    func updateUIViewController(_ vc: TimetableWebView.WebContainerViewController, context: Context) {
        context.coordinator.onPage = onPage
        context.coordinator.onReport = onReport
    }

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKDownloadDelegate {
        var onPage: (URL?) -> Void = { _ in }
        var onReport: (URL) -> Void = { _ in }

        /// Where each download is being saved, so `downloadDidFinish` can hand the file on.
        private var destinations: [ObjectIdentifier: URL] = [:]

        /// Schemes the web view loads itself; anything else is an app link for iOS to open.
        private static let webSchemes: Set<String> = ["http", "https", "about", "data", "blob", "javascript"]

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            onPage(webView.url)
        }

        // Links that open a new window (e.g. the report) load in this web view instead.
        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                     for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            if navigationAction.targetFrame == nil {
                webView.load(navigationAction.request)
            }
            return nil
        }

        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
            // Hand app links (e.g. Okta Verify) to iOS, or the sign-in falls back to the password step.
            if let url = navigationAction.request.url,
               let scheme = url.scheme?.lowercased(),
               !Self.webSchemes.contains(scheme) {
                await UIApplication.shared.open(url)
                return .cancel
            }
            return navigationAction.shouldPerformDownload ? .download : .allow
        }

        // Download PDFs (the studies report) instead of showing them.
        func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse) async -> WKNavigationResponsePolicy {
            let isPDF = navigationResponse.response.mimeType == "application/pdf"
            return isPDF || !navigationResponse.canShowMIMEType ? .download : .allow
        }

        func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
            download.delegate = self
        }

        func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) {
            download.delegate = self
        }

        func download(_ download: WKDownload, decideDestinationUsing response: URLResponse,
                      suggestedFilename: String) async -> URL? {
            let name = suggestedFilename.isEmpty ? "StudiesReport.pdf" : suggestedFilename
            let url = FileManager.default.temporaryDirectory.appending(path: name)
            try? FileManager.default.removeItem(at: url)
            destinations[ObjectIdentifier(download)] = url
            return url
        }

        func downloadDidFinish(_ download: WKDownload) {
            guard let url = destinations.removeValue(forKey: ObjectIdentifier(download)) else { return }
            onReport(url)
        }

        func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
            destinations.removeValue(forKey: ObjectIdentifier(download))
        }
    }
}

/// mySI-net sign-in and studies report, inside the app. The tip at the bottom changes once the
/// student is past UQ's sign-in pages.
struct MySINetView: View {
    @Environment(ImportReport.self) private var report
    @Environment(\.dismiss) private var dismiss
    @Binding var path: NavigationPath

    @State private var pageURL: URL?

    /// True while on UQ's or Okta's sign-in pages.
    private var isSigningIn: Bool {
        guard let host = pageURL?.host() else { return true }
        return ["auth.uq.edu.au", "signin.uq.edu.au", "okta.com"].contains { host.contains($0) }
    }

    var body: some View {
        VStack(spacing: 16) {
            header

            ReportWebView(onPage: { pageURL = $0 },
                          onReport: { file in
                              ReportWebSession.end()
                              report.downloadedFile = file
                              path.append(CoursesDestination.reportFound)
                          })
                .clipShape(RoundedRectangle(cornerRadius: Layout.radiusCard))
                .overlay(RoundedRectangle(cornerRadius: Layout.radiusCard).strokeBorder(Color.inkBorder, lineWidth: 2))

            Group {
                if isSigningIn {
                    DegreeInfoCard(title: "You are signing in on UQ’s page",
                                   message: "Koalified can’t see your password. After you sign in, open Studies report.",
                                   bgColor: Color.tintMint)
                } else {
                    DegreeInfoCard(title: "Tap Download studies report",
                                   message: "Koalified will pick up the file as soon as it finishes downloading.",
                                   bgColor: Color.tintMint)
                }
            }
            .animation(.snappy, value: isSigningIn)
        }
        .padding(.bottom, 8)
        .mainContainerStyling()
        .toolbar(.hidden, for: .navigationBar)
    }

    private var header: some View {
        ZStack {
            Text(pageURL?.host() ?? ReportWebSession.startURL.host() ?? "")
                .font(.fredoka(.caption, .semibold))
                .foregroundStyle(Color.textSecondary)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(Color.cardSurface, in: Capsule())
                .overlay(Capsule().strokeBorder(Color.inkBorder, lineWidth: 1.5))

            HStack {
                Button("Cancel") {
                    ReportWebSession.end()
                    dismiss()
                }
                .font(.fredoka(.subheadline, .semibold))
                .foregroundStyle(Color.greenDeep)
                Spacer()
            }
        }
        .padding(.top, 8)
    }
}
