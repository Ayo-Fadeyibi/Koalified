//
//  AssessmentSheet.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 28/11/2026.
//

import SwiftUI
import WebKit

/// One row of a course profile's assessment summary table, as read by `AssessmentWebView.Coordinator.finder`.
struct ScrapedAssessment: Decodable, Hashable {
    let category: String
    let task: String
    let weighting: Weighting
    let dueDates: [DueEntry]
    let isHurdle: Bool

    struct Weighting: Decodable, Hashable {
        enum Kind: String, Decodable {
            case percentage
            case passFail = "pass_fail"
            case formative, component, other
        }

        let kind: Kind
        /// Only set when `kind` is `.percentage`.
        let percent: Double?
        let rawText: String

        enum CodingKeys: String, CodingKey {
            case kind = "type"
            case percent
            case rawText = "raw_text"
        }
    }

    struct DueEntry: Decodable, Hashable {
        enum Kind: String, Decodable {
            case range, datetime, date
            case weekLabel = "week_label"
            /// Text with no date, or several dates that can't be told apart.
            case note
        }

        let kind: Kind
        /// The part of `rawText` that matched, e.g. "16/08/2024 4:00 pm". Nil for notes.
        let extracted: String?
        let rawText: String

        enum CodingKeys: String, CodingKey {
            case kind, extracted
            case rawText = "raw_text"
        }
    }

    enum CodingKeys: String, CodingKey {
        case category = "assessment_category"
        case task = "assessment_task"
        case weighting = "assessment_weighting"
        case dueDates = "assessment_due_date"
        case isHurdle = "assessment_hurdle"
    }
}

/// Owns the course profile web view while the sheet is open.
/// SwiftUI can rebuild the sheet's views (e.g. when the app comes back from the background), and a rebuilt
/// web view would lose the page the person had navigated to, so the web view lives here instead and is
/// handed back to whichever view is on screen. Ended on Done or once the assessments are read.
final class AssessmentWebSession {
    private(set) static var current: AssessmentWebSession?

    let webView: WKWebView
    let coordinator: AssessmentWebView.Coordinator

    private init(url: URL) {
        coordinator = AssessmentWebView.Coordinator()

        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.preferences.javaScriptCanOpenWindowsAutomatically = true

        // Only the main frame holds the assessment table
        config.userContentController.addUserScript(
            WKUserScript(source: AssessmentWebView.Coordinator.finder, injectionTime: .atDocumentEnd, forMainFrameOnly: true)
        )
        config.userContentController.add(coordinator, name: "assessments")

        webView = WKWebView(frame: .zero, configuration: config)
        webView.uiDelegate = coordinator
        webView.navigationDelegate = coordinator
        webView.load(URLRequest(url: url))
    }

    /// The session in progress, or a new one that starts loading `url`.
    static func resume(url: URL) -> AssessmentWebSession {
        if let current { return current }
        let session = AssessmentWebSession(url: url)
        current = session
        return session
    }

    /// Loads the page again after a failed load, e.g. once the phone is back online.
    /// If nothing has loaded yet, starts from `url`.
    static func retry(url: URL) {
        guard let webView = current?.webView else { return }
        if webView.backForwardList.currentItem == nil {
            webView.load(URLRequest(url: url))
        } else {
            webView.reload()
        }
    }

    /// Throws the web view away. The next `resume` starts from the course page again.
    static func end() {
        guard let current else { return }
        // The content controller holds its message handler strongly, so drop it or the coordinator leaks.
        current.webView.configuration.userContentController.removeScriptMessageHandler(forName: "assessments")
        current.webView.removeFromSuperview()
        self.current = nil
    }
}

struct AssessmentWebView: UIViewControllerRepresentable {
    let url: URL
    let onAssessments: ([ScrapedAssessment]) -> Void
    /// Called when a page fails to load because the phone has no connection.
    let onOffline: () -> Void

    func makeCoordinator() -> Coordinator { AssessmentWebSession.resume(url: url).coordinator }

    func makeUIViewController(context: Context) -> WebContainerViewController {
        context.coordinator.onAssessments = onAssessments
        context.coordinator.onOffline = onOffline
        return WebContainerViewController(webView: AssessmentWebSession.resume(url: url).webView)
    }

    func updateUIViewController(_ vc: WebContainerViewController, context: Context) {
        // Keep the callbacks current in case the view that presented the sheet was rebuilt.
        context.coordinator.onAssessments = onAssessments
        context.coordinator.onOffline = onOffline
    }

    // No dismantleUIViewController: the web view belongs to `AssessmentWebSession`, so the page
    // survives a rebuilt view. `AssessmentWebSession.end()` does the cleanup.

    /// Plain UIViewController that shows the session's web view. The web view is added as a subview,
    /// not used as `view`, so a rebuilt container can take it over from the old one.
    final class WebContainerViewController: UIViewController {
        let webView: WKWebView

        init(webView: WKWebView) {
            self.webView = webView
            super.init(nibName: nil, bundle: nil)
        }

        required init?(coder: NSCoder) { fatalError() }

        override func viewDidLoad() {
            super.viewDidLoad()
            attachWebView()
        }

        override func viewWillAppear(_ animated: Bool) {
            super.viewWillAppear(animated)
            // If another container briefly took the web view, take it back.
            attachWebView()
        }

        private func attachWebView() {
            guard webView.superview !== view else { return }
            webView.frame = view.bounds
            webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            view.addSubview(webView)   // also removes it from any previous container
        }
    }

    final class Coordinator: NSObject, WKScriptMessageHandler, WKUIDelegate, WKNavigationDelegate {
        /// Set by the view on screen; updated if that view is rebuilt.
        var onAssessments: ([ScrapedAssessment]) -> Void = { _ in }
        var onOffline: () -> Void = {}

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            reportIfOffline(error)
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            reportIfOffline(error)
        }

        /// Only no-connection failures show the offline screen. Others (e.g. a cancelled load when the
        /// page redirects) are left to the page itself.
        private func reportIfOffline(_ error: Error) {
            let nsError = error as NSError
            guard nsError.domain == NSURLErrorDomain,
                  URLError.Code(rawValue: nsError.code).meansOffline else { return }
            onOffline()
        }

        /// Reads the assessment summary table of a UQ course profile and posts it to the "assessments"
        /// handler as a JSON array. Each item has the same shape as the Python `parse_assessments` output:
        /// `assessment_category`, `assessment_task`, `assessment_weighting` {type, percent, raw_text},
        /// `assessment_due_date` [{kind, extracted, raw_text}] and `assessment_hurdle`.
        /// Pages without the table (e.g. the course page before the profile is opened) post nothing.
        static let finder = #"""
        (function () {
          var DATE = /\d{1,2}\/\d{1,2}\/\d{4}/.source;
          var TIME = /\d{1,2}:\d{2}\s*[ap]m/.source;
          var DASH = /[-–—]/.source;

          var MONTH = /(?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*\b/.source;
          var WEEKDAY = /(?:Mon|Tue|Wed|Thu|Fri|Sat|Sun)[a-z]*/.source;
          // "16 August 2024", "Friday 3rd October", "8th May", "26 Feb 18"
          var WRITTEN_DATE =
            '(?:' + WEEKDAY + ',?\\s+)?\\d{1,2}(?:st|nd|rd|th)?\\s+' + MONTH +
            '(?:\\s+\\d{2,4}(?![\\d:.]|\\s*[ap]m))?';
          var ANY_DATE = '(?:' + DATE + '|' + WRITTEN_DATE + ')';
          // "4:00 pm", "1.00 pm", "4pm", "16:00"
          var ANY_TIME = /(?:\d{1,2}(?:[:.]\d{2})?\s*[ap]m|\d{1,2}:\d{2})/.source;

          var RANGE_SEARCH = new RegExp(
            '(' + ANY_DATE + '(?:,?\\s+' + ANY_TIME + ')?\\s*' + DASH + '\\s*' + ANY_DATE +
            '(?:,?\\s+' + ANY_TIME + ')?)', 'i');
          var DATETIME_SEARCH = new RegExp(
            '(' + ANY_DATE + ',?\\s+' + ANY_TIME + '|' + ANY_TIME + ',?\\s+' + ANY_DATE + ')', 'i');
          var DATE_SEARCH_ALL = new RegExp('(' + ANY_DATE + ')', 'gi');
          var DATE_SEARCH = new RegExp('(' + ANY_DATE + ')', 'i');
          var WEEK_SEARCH = new RegExp(
            '((?:(?:Mon|Tue|Wed|Thu|Fri|Sat|Sun)\\w*,?\\s*)?' +
            '(?:Exam\\s+Week|Week)\\s*\\d+(?:\\s*' + DASH + '\\s*(?:Week\\s*)?\\d+)?' +
            '(?:,?\\s*(?:Mon|Tue|Wed|Thu|Fri|Sat|Sun)\\w*(?:\\s+' + TIME + ')?)?' +
            '|In-semester\\s+' + WEEKDAY +
            '|(?:(?:End of Semester|End of year|Central)\\s+)?Exam(?:ination)?\\s+Period)', 'i');
          var WEIGHT_PCT_RE = /^(\d+(?:\.\d+)?)\s*%\s*(.*)$/;

          function cleanText(raw) {
            return (raw || '').split(/\s+/).filter(Boolean).join(' ');
          }

          /// Like BeautifulSoup's get_text('\n'): every text node, one per line.
          function textLines(el) {
            var parts = [];
            var walker = document.createTreeWalker(el, NodeFilter.SHOW_TEXT);
            while (walker.nextNode()) { parts.push(walker.currentNode.data); }
            return parts.join('\n').split(/\r\n|\r|\n/);
          }

          function parseWeighting(raw) {
            var text = cleanText(raw);
            var lower = text.toLowerCase();
            var m = text.match(WEIGHT_PCT_RE);
            if (m) { return { type: 'percentage', percent: parseFloat(m[1]), raw_text: text }; }
            if (lower.indexOf('pass/fail') !== -1 || lower.indexOf('pass or fail') !== -1) {
              return { type: 'pass_fail', percent: null, raw_text: text };
            }
            if (lower.indexOf('formative') !== -1) { return { type: 'formative', percent: null, raw_text: text }; }
            if (lower.indexOf('component') !== -1) { return { type: 'component', percent: null, raw_text: text }; }
            return { type: 'other', percent: null, raw_text: text };
          }

          function parseDueEntry(text) {
            var m = text.match(RANGE_SEARCH);
            if (m) { return { kind: 'range', extracted: m[1], raw_text: text }; }
            // Several separate dates in one sentence ("opens 8am Mon 12 Aug ... due 4pm Fri 16 Aug")
            // are ambiguous, so keep them visible as a note instead of guessing which is the due date.
            if ((text.match(DATE_SEARCH_ALL) || []).length > 1) {
              return { kind: 'note', extracted: null, raw_text: text };
            }
            m = text.match(DATETIME_SEARCH);
            if (m) { return { kind: 'datetime', extracted: m[1], raw_text: text }; }
            m = text.match(DATE_SEARCH);
            if (m) { return { kind: 'date', extracted: m[1], raw_text: text }; }
            m = text.match(WEEK_SEARCH);
            if (m) { return { kind: 'week_label', extracted: m[1], raw_text: text }; }
            return { kind: 'note', extracted: null, raw_text: text };
          }

          function parseDueDates(cell) {
            var blocks = cell.querySelectorAll('p, li');
            var lines = blocks.length
              ? Array.prototype.map.call(blocks, function (b) { return cleanText(b.textContent); })
              : textLines(cell).map(cleanText);
            return lines.filter(Boolean).map(parseDueEntry);
          }

          /// Older profile layout: a bare table headed 'Assessment Task' / 'Due Date' / 'Weighting'.
          function legacyRows() {
            var tables = document.querySelectorAll('table');
            for (var i = 0; i < tables.length; i++) {
              var first = tables[i].querySelector('td') || tables[i].querySelector('th');
              if (first && cleanText(first.textContent).toLowerCase() === 'assessment task') {
                return Array.prototype.slice.call(tables[i].querySelectorAll('tbody tr'));
              }
            }
            return [];
          }

          function parseAssessments() {
            var rows = Array.prototype.slice.call(
              document.querySelectorAll('#assessment--section .assessment-summary-table tbody tr'));
            var legacy = rows.length === 0;
            if (legacy) { rows = legacyRows(); }
            var assessments = [];

            rows.forEach(function (row) {
              var cells = Array.prototype.filter.call(row.children, function (c) { return c.tagName === 'TD'; });
              if (cells.length < 4) { return; }

              var taskCell = legacy ? cells[0] : cells[1];
              var category = cleanText(cells[0].textContent);
              var named = taskCell;
              if (legacy) {
                // <a><em>Category</em><br> Task name </a>
                // Work on a copy so the page itself isn't changed when the category is taken out.
                named = taskCell.cloneNode(true);
                var em = named.querySelector('em');
                category = em ? cleanText(em.textContent) : '';
                if (em) { em.remove(); }
              }
              var link = named.querySelector('a');
              var task = cleanText((link || named).textContent);

              var iconList = taskCell.querySelector('ul.icon-list');
              var hurdle = iconList !== null && (
                iconList.querySelector('li.icon--standard--alert-triangle') !== null ||
                iconList.textContent.toLowerCase().indexOf('hurdle') !== -1
              );

              var dueCell = legacy ? cells[1] : cells[3];
              var weightCell = cells[2];
              assessments.push({
                assessment_category: category,
                assessment_task: task,
                assessment_weighting: parseWeighting(weightCell.textContent),
                assessment_due_date: parseDueDates(dueCell),
                assessment_hurdle: hurdle
              });
            });

            return assessments;
          }

          var sent = false;
          function scan() {
            if (sent) { return true; }
            var assessments = parseAssessments();
            if (assessments.length === 0) { return false; }
            sent = true;
            window.webkit.messageHandlers.assessments.postMessage(JSON.stringify(assessments));
            return true;
          }
          if (scan()) { return; }
          // The table can render after the page loads, so keep looking for a while.
          var tries = 0;
          var timer = setInterval(function () {
            if (scan() || ++tries >= 40) { clearInterval(timer); }
          }, 1500);
        })();
        """#

        /// Schemes the web view loads itself; anything else is an app link for iOS to open.
        private static let webSchemes: Set<String> = ["http", "https", "about", "data", "blob", "javascript"]

        private var hasReported = false

        func userContentController(_ c: WKUserContentController, didReceive message: WKScriptMessage) {
            guard !hasReported,
                  let json = message.body as? String,
                  let data = json.data(using: .utf8),
                  let assessments = try? JSONDecoder().decode([ScrapedAssessment].self, from: data),
                  !assessments.isEmpty else { return }
            hasReported = true
            onAssessments(assessments)
        }

        func webView(
            _ webView: WKWebView,
            createWebViewWith configuration: WKWebViewConfiguration,
            for navigationAction: WKNavigationAction,
            windowFeatures: WKWindowFeatures
        ) -> WKWebView? {
            if navigationAction.targetFrame == nil {
                webView.load(navigationAction.request)
            }
            return nil
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            // A web view can't open app links (mailto:, tel:, ...) and silently drops them. Hand them to iOS like Safari does.
            if let url = navigationAction.request.url,
               let scheme = url.scheme?.lowercased(),
               !Self.webSchemes.contains(scheme) {
                UIApplication.shared.open(url)
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }
    }
}

struct AssessmentSheet: View {
    let courseCode: String
    let onAssessments: ([ScrapedAssessment]) -> Void
    let onDone: () -> Void

    private var targetURL: URL {
        var components = URLComponents(string: "https://programs-courses.uq.edu.au/course.html")!
        components.queryItems = [URLQueryItem(name: "course_code", value: courseCode)]
        return components.url!
    }
    /// True after a page failed to load because the phone has no connection.
    @State private var isOffline = false

    var body: some View {
        NavigationStack {
            AssessmentWebView(
                url: targetURL,
                onAssessments: { assessments in
                    AssessmentWebSession.end()
                    onAssessments(assessments)
                },
                onOffline: { withAnimation(.easeOut(duration: 0.25)) { isOffline = true } }
            )
            .overlay {
                if isOffline {
                    offlineCard
                        .transition(.scale(scale: 0.95).combined(with: .opacity))
                }
            }
            .navigationTitle("Course Assessments")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        AssessmentWebSession.end()
                        onDone()
                    }
                    .font(.fredoka(.subheadline, .bold))
                }
            }
        }
        .interactiveDismissDisabled()
    }

    /// Covers the web view (which would show a blank or browser error page) with a plain explanation.
    private var offlineCard: some View {
        ZStack(alignment: .top) {
            Color.screenBackground.ignoresSafeArea()
            EmptyStateView(
                header1: "No connection",
                title1: "You're offline",
                message1: "Connect to Wi-Fi or mobile data, then try again to load the course profile.",
                primaryTitle1: "Try again",
                primaryAction1: {
                    withAnimation(.easeIn(duration: 0.2)) { isOffline = false }
                    AssessmentWebSession.retry(url: targetURL)
                }
            )
            .padding(Layout.screenPadding)
        }
    }
}

#Preview {
    AssessmentSheet(courseCode: "chem1100", onAssessments: { _ in }, onDone: {})
}
