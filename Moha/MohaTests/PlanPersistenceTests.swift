import SwiftData
import XCTest
@testable import Moha

@MainActor
final class PlanPersistenceTests: XCTestCase {
    func testPlanFieldsRoundTrip() throws {
        let container = try makeContainer()
        let context = ModelContext(container)
        let createdAt = Date(timeIntervalSince1970: 1_700_000_000)
        let plan = Plan(
            planDate: CalendarDay(year: 2026, month: 7, day: 31),
            title: "수학 문제 풀이",
            timePeriod: .evening,
            startTime: PlanTime(hour: 19, minute: 30),
            priority: .high,
            memo: "오답 문제 다시 보기",
            createdAt: createdAt
        )
        context.insert(plan)
        try context.save()

        let fetchedPlan = try XCTUnwrap(
            ModelContext(container).fetch(FetchDescriptor<Plan>()).first
        )

        XCTAssertEqual(fetchedPlan.id, plan.id)
        XCTAssertEqual(fetchedPlan.title, "수학 문제 풀이")
        XCTAssertEqual(fetchedPlan.planDate, CalendarDay(year: 2026, month: 7, day: 31))
        XCTAssertEqual(fetchedPlan.timePeriodRawValue, PlanTimePeriod.evening.rawValue)
        XCTAssertEqual(fetchedPlan.timePeriod, .evening)
        XCTAssertEqual(fetchedPlan.startHour, 19)
        XCTAssertEqual(fetchedPlan.startMinute, 30)
        XCTAssertEqual(fetchedPlan.startTime, PlanTime(hour: 19, minute: 30))
        XCTAssertEqual(fetchedPlan.priorityRawValue, PlanPriority.high.rawValue)
        XCTAssertEqual(fetchedPlan.priority, .high)
        XCTAssertEqual(fetchedPlan.memo, "오답 문제 다시 보기")
        XCTAssertEqual(fetchedPlan.createdAt, createdAt)
    }

    func testPlanWithoutStartTimePersistsNilComponents() throws {
        let container = try makeContainer()
        let context = ModelContext(container)
        context.insert(Plan(planDate: CalendarDay(year: 2026, month: 7, day: 31), title: "읽기"))
        try context.save()

        let fetchedPlan = try XCTUnwrap(
            ModelContext(container).fetch(FetchDescriptor<Plan>()).first
        )

        XCTAssertNil(fetchedPlan.startHour)
        XCTAssertNil(fetchedPlan.startMinute)
        XCTAssertNil(fetchedPlan.startTime)
    }

    private func makeContainer() throws -> ModelContainer {
        let schema = Schema([Plan.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return try ModelContainer(for: schema, configurations: [configuration])
    }
}
