import WidgetKit
import SwiftData


struct NextClassProvider: TimelineProvider{
    
    var sampleEntry: NextClassEntry = NextClassEntry(date: .now, next: ClassSnapshot(courseCode: "COMP3400", typeLabel: "Tutorial", start: .now.addingTimeInterval(20 * 60), end: .now.addingTimeInterval(80 * 60), room: "18-026", building: "Advanced Engineering"))
    
    func placeholder(in context: Context) -> NextClassEntry {
        return sampleEntry
    }
    
    func getSnapshot(in context: Context, completion: @escaping (NextClassEntry) -> Void) {
        // The gallery shows a sample; a placed widget shows the real timetable straight away.
        if context.isPreview {
            completion(sampleEntry)
        } else {
            let sessions = loadClassSessions()
            completion(entry(at: .now, from: sessions))
        }
    }

    /// The class running or next to start at `moment`, on any day.
    private func entry(at moment: Date, from sessions: [ClassSession]) -> NextClassEntry {
        let next = sessions.filter { $0.end > moment }.min { $0.start < $1.start }
        return NextClassEntry(date: moment, next: next.map(makeSnapshot), hasTimetable: !sessions.isEmpty)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<NextClassEntry>) -> Void) {
        let sessions = loadClassSessions()
        let now = Date.now
        let calendar = Calendar.current
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) ?? now.addingTimeInterval(86400)

        // The widget changes when a class starts or ends, and at midnight when "Tomorrow" becomes today.
        var moments: Set<Date> = [now, tomorrow]
        for session in sessions.filter({ $0.end > now }).sorted(by: { $0.start < $1.start }).prefix(8) {
            if session.start > now && session.start < tomorrow { moments.insert(session.start) }
            if session.end < tomorrow { moments.insert(session.end) }
        }

        let entries = moments.sorted().map { entry(at: $0, from: sessions) }
        completion(Timeline(entries: entries, policy: .after(tomorrow)))
    }
}
