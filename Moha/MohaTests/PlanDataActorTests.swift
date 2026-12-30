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
}
