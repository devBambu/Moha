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

        XCTAssertEqual(plans, [plan])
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

        XCTAssertEqual(plans, [plan])
        XCTAssertTrue(emptyPlans.isEmpty)
    }

    func testFetchingCountReturnsAllPlansOnlyForSelectedDate() async throws {
        let dataActor = try await PlanDataActor.make(isStoredInMemoryOnly: true)
        let date = CalendarDay(year: 2026, month: 7, day: 31)
        let otherDate = CalendarDay(year: 2026, month: 8, day: 1)
        let emptyDate = CalendarDay(year: 2026, month: 8, day: 2)
        for index in 0..<25 {
            try await dataActor.save(Plan(planDate: date, title: "작업 \(index)"))
        }
        try await dataActor.save(Plan(planDate: otherDate, title: "다른 날짜"))

        let count = try await dataActor.fetchPlanCount(on: date)
        let otherCount = try await dataActor.fetchPlanCount(on: otherDate)
        let emptyCount = try await dataActor.fetchPlanCount(on: emptyDate)
        let plans = try await dataActor.fetchPlans(on: date)

        XCTAssertEqual(count, 25)
        XCTAssertEqual(otherCount, 1)
        XCTAssertEqual(emptyCount, 0)
        XCTAssertEqual(plans.count, 20)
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

        XCTAssertEqual(first.count, 20)
        XCTAssertEqual(second.count, 20)
        XCTAssertEqual(third.count, 5)
        XCTAssertTrue(end.isEmpty)
        XCTAssertEqual(first + second + third, expected)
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
            loaded.append(contentsOf: page)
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
        let count = try await dataActor.fetchPlanCount(on: date)

        XCTAssertEqual(page, [expected])
        XCTAssertEqual(count, 1)
    }
}
