//
//  DemoDataTests.swift
//  KoalifiedUnitTests
//

import XCTest
import SwiftData
@testable import Koalified

@MainActor
final class DemoDataTests: XCTestCase {

    private var container: ModelContainer!
    private var context: ModelContext { container.mainContext }

    override func setUp() async throws {
        container = try ModelContainer(for: AppStore.schema,
                                       configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        UserDefaults.standard.removeObject(forKey: DemoData.isLoadedKey)
    }

    override func tearDown() async throws {
        DemoData.remove(from: context)
        container = nil
    }

    private func count<T: PersistentModel>(_ type: T.Type) throws -> Int {
        try context.fetchCount(FetchDescriptor<T>())
    }

    private func date(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    func testLoadThenRemoveLeavesNothing() throws {
        DemoData.load(into: context)
        XCTAssertTrue(DemoData.isLoaded)
        XCTAssertEqual(try count(Course.self), 4)
        XCTAssertEqual(try count(Report.self), 1)

        DemoData.remove(from: context)
        try context.save()
        XCTAssertFalse(DemoData.isLoaded)
        XCTAssertEqual(try count(Course.self), 0)
        XCTAssertEqual(try count(ClassSession.self), 0)
        XCTAssertEqual(try count(AssessmentItem.self), 0)
        XCTAssertEqual(try count(CourseGoal.self), 0)
        XCTAssertEqual(try count(Report.self), 0)
        XCTAssertEqual(try count(DegreeGoal.self), 0)
        XCTAssertEqual(try count(SemesterGoal.self), 0)
        XCTAssertEqual(try count(DegreePlan.self), 0)
        XCTAssertEqual(try count(PlannedCourse.self), 0)
        XCTAssertEqual(try count(UserDetails.self), 0)
    }

    func testRemoveKeepsWhatTheUserAdded() throws {
        DemoData.load(into: context)
        context.insert(Course(courseCode: "PHYS1001", term: .S2, year: 2026, color: .green))
        let plan = try XCTUnwrap(context.fetch(FetchDescriptor<DegreePlan>()).first)
        let planned = PlannedCourse(courseCode: "COMP4403", term: .S1, year: 2027)
        context.insert(planned)
        planned.plan = plan
        try context.save()

        DemoData.remove(from: context)
        try context.save()
        XCTAssertEqual(try context.fetch(FetchDescriptor<Course>()).map(\.courseCode), ["PHYS1001"])
        XCTAssertEqual(try context.fetch(FetchDescriptor<PlannedCourse>()).map(\.courseCode), ["COMP4403"])
        XCTAssertEqual(try count(DegreePlan.self), 1)
    }

    func testNeverMixesIntoExistingCourses() throws {
        context.insert(Course(courseCode: "PHYS1001", term: .S2, year: 2026, color: .green))
        DemoData.load(into: context)
        XCTAssertFalse(DemoData.isLoaded)
        XCTAssertEqual(try count(Course.self), 1)
    }

    /// Today must have a class to show on a Sunday, before breakfast, in the afternoon and near midnight.
    func testAlwaysHasAClassToShowToday() throws {
        for now in [date(6, 6), date(6, 14), date(6, 23, 55), date(7, 18)] {
            DemoData.load(into: context, now: now)
            let sessions = try context.fetch(FetchDescriptor<ClassSession>())
            XCTAssertFalse(findUpcomingSessions(from: sessions, now: now).isEmpty, "\(now)")
            XCTAssertTrue(sessions.allSatisfy { $0.end > $0.start }, "\(now)")
            DemoData.remove(from: context)
            try context.save()
        }
    }
}
