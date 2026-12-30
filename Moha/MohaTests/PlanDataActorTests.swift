import SwiftData
import XCTest
@testable import Moha

@MainActor
final class PlanDataActorTests: XCTestCase {
    func testSavingAndFetchingPreservesPlanFields() async throws {
        let dataActor = try await PlanDataActor.make(isStoredInMemoryOnly: true)
        let date = CalendarDay(year: 2026, month: 7, day: 31)
        let plan = Plan(
            planDate: date,
            title: "자료 조사",
            timePeriod: .morning,
            startTime: PlanTime(hour: 9, minute: 30),
            priority: .high,
            memo: "공유할 내용 정리"
        )

        try await dataActor.save(plan)
        let plans = try await dataActor.fetchPlans(on: date)
        let savedPlans = try ModelContext(dataActor.modelContainer).fetch(FetchDescriptor<PlanPayload>())

        XCTAssertEqual(plans.plans, [plan])
        XCTAssertEqual(savedPlans.map { $0.toPlan() }, [plan])
    }

    func testFetchingOnlyReturnsPlansForSelectedDate() async throws {
        let dataActor = try await PlanDataActor.make(isStoredInMemoryOnly: true)
        let date = CalendarDay(year: 2026, month: 7, day: 31)
        let plan = Plan(planDate: date, title: "오늘 작업")
        try await dataActor.save(plan)
        try await dataActor.save(Plan(
            planDate: CalendarDay(year: 2026, month: 8, day: 1),
            title: "다른 날짜"
        ))

        let plans = try await dataActor.fetchPlans(on: date)
        let emptyPlans = try await dataActor.fetchPlans(on: CalendarDay(year: 2026, month: 8, day: 2))

        XCTAssertEqual(plans.plans, [plan])
        XCTAssertTrue(emptyPlans.plans.isEmpty)
    }

    func testPagesKeepStableOrderAcrossMatchingTimesAndCreationDates() async throws {
        let dataActor = try await PlanDataActor.make(isStoredInMemoryOnly: true)
        let date = CalendarDay(year: 2026, month: 7, day: 31)
        let createdAt = Date(timeIntervalSince1970: 1_700_000_000)
        let expected = (0..<45).map { index in
            Plan(
                id: UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", index))!,
                planDate: date,
                title: "작업 \(index)",
                timePeriod: .morning,
                startTime: PlanTime(hour: 9, minute: 0),
                createdAt: createdAt
            )
        }
        for plan in expected.reversed() {
            try await dataActor.save(plan)
        }

        let first = try await dataActor.fetchPlans(on: date)
        let second = try await dataActor.fetchPlans(on: date, offset: 20)
        let third = try await dataActor.fetchPlans(on: date, offset: 40)
        let end = try await dataActor.fetchPlans(on: date, offset: 45)

        XCTAssertEqual(first.plans.count, 20)
        XCTAssertEqual(second.plans.count, 20)
        XCTAssertEqual(third.plans.count, 5)
        XCTAssertTrue(end.plans.isEmpty)
        XCTAssertEqual(first.totalCount, 45)
        XCTAssertEqual(second.totalCount, 45)
        XCTAssertEqual(first.plans + second.plans + third.plans, expected)
    }

    func testPagesFollowTimePeriodsAndPlaceUntimedPlansLast() async throws {
        let dataActor = try await PlanDataActor.make(isStoredInMemoryOnly: true)
        let date = CalendarDay(year: 2026, month: 7, day: 31)
        var expected: [Plan] = []
        for period in PlanTimePeriod.allCases {
            expected.append(Plan(planDate: date, title: "\(period.rawValue) 이른 시각",
                                 timePeriod: period, startTime: PlanTime(hour: 8, minute: 30)))
            expected.append(Plan(planDate: date, title: "\(period.rawValue) 늦은 시각",
                                 timePeriod: period, startTime: PlanTime(hour: 9, minute: 0)))
            expected.append(Plan(planDate: date, title: "\(period.rawValue) 시각 없음", timePeriod: period))
        }
        for plan in expected.reversed() {
            try await dataActor.save(plan)
        }
        var loaded: [Plan] = []
        for offset in stride(from: 0, to: expected.count, by: 5) {
            let page = try await dataActor.fetchPlans(on: date, offset: offset, limit: 5)
            loaded.append(contentsOf: page.plans)
            XCTAssertEqual(page.totalCount, expected.count)
        }

        XCTAssertEqual(loaded, expected)
    }

    func testPagingKeepsFallbackForUnknownPeriodAndIncompleteTime() async throws {
        let dataActor = try await PlanDataActor.make(isStoredInMemoryOnly: true)
        let date = CalendarDay(year: 2026, month: 7, day: 31)
        let expected = Plan(planDate: date, title: "기존 데이터")
        let payload = PlanPayload(plan: expected)
        payload.timePeriodRawValue = "unknown"
        payload.startHour = 9
        payload.startMinute = nil
        let context = ModelContext(dataActor.modelContainer)
        context.insert(payload)
        try context.save()

        let page = try await dataActor.fetchPlans(on: date)

        XCTAssertEqual(page.plans, [expected])
        XCTAssertEqual(page.totalCount, 1)
    }
}
