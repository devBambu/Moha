import SwiftData
import XCTest
@testable import Moha

@MainActor
final class PlanStoreTests: XCTestCase {
    func testCountRetryStopsAfterSuccess() async throws {
        var attempts = 0
        let store = PlanStore(modelContext: try PlanTestSupport.makeContext(), fetchPlanCount: { _ in
            attempts += 1
            if attempts == 1 { throw CountLoadError.failed }
            return 2
        })

        await store.planCountLoadTask?.value

        XCTAssertEqual(attempts, 2)
        XCTAssertEqual(store.state.selectedDatePlanCount, 2)
        XCTAssertFalse(store.state.isPlanCountLoadFailed)
    }

    func testCountFailureIsReportedAfterThreeAttempts() async throws {
        var attempts = 0
        let store = PlanStore(modelContext: try PlanTestSupport.makeContext(), fetchPlanCount: { _ in
            attempts += 1
            throw CountLoadError.failed
        })
        XCTAssertFalse(store.state.isPlanCountLoadFailed)

        await store.planCountLoadTask?.value

        XCTAssertEqual(attempts, 3)
        XCTAssertTrue(store.state.isPlanCountLoadFailed)
    }

    func testChangingDateCancelsPreviousCountRetry() async throws {
        var attempts = 0
        let firstAttempt = expectation(description: "최초 조회 실패")
        let store = PlanStore(modelContext: try PlanTestSupport.makeContext(), fetchPlanCount: { _ in
            attempts += 1
            if attempts == 1 {
                firstAttempt.fulfill()
                throw CountLoadError.failed
            }
            return 5
        })
        let otherDate = CalendarDay(year: 2026, month: 8, day: 1)
        let previousTask = try XCTUnwrap(store.planCountLoadTask)
        await fulfillment(of: [firstAttempt], timeout: 2)

        store.send(.selectDate(otherDate))
        await store.planCountLoadTask?.value
        await previousTask.value

        XCTAssertTrue(previousTask.isCancelled)
        XCTAssertEqual(attempts, 2)
        XCTAssertEqual(store.state.selectedDate, otherDate)
        XCTAssertEqual(store.state.selectedDatePlanCount, 5)
        XCTAssertFalse(store.state.isPlanCountLoadFailed)
    }

    func testInitialStateSelectsTodayInProvidedTimeZone() throws {
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let utcCalendar = DateTestSupport.calendar(in: "UTC")
        let now = DateTestSupport.date(year: 2026, month: 7, day: 30, hour: 15, calendar: utcCalendar)
        let store = PlanStore(modelContext: try PlanTestSupport.makeContext(), now: now, calendar: calendar)
        let expected = CalendarDay(year: 2026, month: 7, day: 31)

        XCTAssertEqual(store.state.selectedDate, expected)
        XCTAssertEqual(store.state.today, expected)
        XCTAssertEqual(store.state.windowAnchorDate, expected)
        XCTAssertEqual(store.visibleDates.count, 21)
        XCTAssertTrue(store.visibleDates.contains(expected))
    }

    func testSelectingDateWithinWindowPreservesWindowAnchor() throws {
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let today = DateTestSupport.date(year: 2026, month: 7, day: 31, calendar: calendar)
        let store = PlanStore(modelContext: try PlanTestSupport.makeContext(), now: today, calendar: calendar)

        store.send(.selectDate(CalendarDay(year: 2026, month: 7, day: 27)))

        XCTAssertEqual(store.state.selectedDate, CalendarDay(year: 2026, month: 7, day: 27))
        XCTAssertEqual(store.state.windowAnchorDate, CalendarDay(year: 2026, month: 7, day: 31))
    }

    func testSelectingDateOutsideWindowRecentersOnItsWeek() throws {
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let today = DateTestSupport.date(year: 2026, month: 7, day: 31, calendar: calendar)
        let selectedDate = CalendarDay(year: 2026, month: 8, day: 31)
        let store = PlanStore(modelContext: try PlanTestSupport.makeContext(), now: today, calendar: calendar)

        store.send(.selectDate(selectedDate))

        XCTAssertEqual(store.state.selectedDate, selectedDate)
        XCTAssertEqual(store.state.windowAnchorDate, selectedDate)
        XCTAssertEqual(store.visibleDates.first, CalendarDay(year: 2026, month: 8, day: 24))
        XCTAssertTrue(store.visibleDates.contains(selectedDate))
    }

    func testSelectTodaySelectsTodayAndKeepsWindowWhenTodayIsVisible() throws {
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let today = DateTestSupport.date(year: 2026, month: 7, day: 31, calendar: calendar)
        let store = PlanStore(modelContext: try PlanTestSupport.makeContext(), now: today, calendar: calendar)
        store.send(.selectDate(CalendarDay(year: 2026, month: 7, day: 27)))

        store.send(.selectToday)

        XCTAssertEqual(store.state.selectedDate, CalendarDay(year: 2026, month: 7, day: 31))
        XCTAssertEqual(store.state.windowAnchorDate, CalendarDay(year: 2026, month: 7, day: 31))
    }

    func testSelectTodayRecentersWindowWhenTodayIsOutsideVisibleRange() throws {
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let today = DateTestSupport.date(year: 2026, month: 7, day: 31, calendar: calendar)
        let store = PlanStore(modelContext: try PlanTestSupport.makeContext(), now: today, calendar: calendar)
        store.send(.selectDate(CalendarDay(year: 2026, month: 8, day: 31)))

        store.send(.selectToday)

        XCTAssertEqual(store.state.selectedDate, CalendarDay(year: 2026, month: 7, day: 31))
        XCTAssertEqual(store.state.windowAnchorDate, CalendarDay(year: 2026, month: 7, day: 31))
        XCTAssertTrue(store.visibleDates.contains(store.state.today))
    }

    func testAppBecameActiveUpdatesTodayAndKeepsSelectionAndWindow() throws {
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let today = DateTestSupport.date(year: 2026, month: 7, day: 31, calendar: calendar)
        let nextDay = DateTestSupport.date(year: 2026, month: 8, day: 1, hour: 10, calendar: calendar)
        let store = PlanStore(modelContext: try PlanTestSupport.makeContext(), now: today, calendar: calendar)
        store.send(.selectDate(CalendarDay(year: 2026, month: 7, day: 27)))

        store.send(.appBecameActive(now: nextDay, calendar: calendar))

        XCTAssertEqual(store.state.today, CalendarDay(year: 2026, month: 8, day: 1))
        XCTAssertEqual(store.state.selectedDate, CalendarDay(year: 2026, month: 7, day: 27))
        XCTAssertEqual(store.state.windowAnchorDate, CalendarDay(year: 2026, month: 7, day: 31))
        XCTAssertFalse(store.isSelectedDateToday)
    }

    func testAppBecameActiveUsesUpdatedTimeZoneForTodayAndDateWindow() throws {
        let initialCalendar = DateTestSupport.calendar(in: "UTC")
        let currentCalendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let now = DateTestSupport.date(year: 2026, month: 11, day: 16, hour: 16, calendar: initialCalendar)
        let store = PlanStore(modelContext: try PlanTestSupport.makeContext(), now: now, calendar: initialCalendar)

        store.send(.appBecameActive(now: now, calendar: currentCalendar))

        XCTAssertEqual(store.state.today, CalendarDay(year: 2026, month: 11, day: 17))
        XCTAssertEqual(store.visibleDates.count, 21)
        XCTAssertTrue(store.visibleDates.contains(store.state.today))
    }

    func testTimeZoneChangeKeepsSelectedDayVisibleAndSelected() throws {
        let seoul = DateTestSupport.calendar(in: "Asia/Seoul")
        let losAngeles = DateTestSupport.calendar(in: "America/Los_Angeles")
        let seoulNow = DateTestSupport.date(year: 2026, month: 11, day: 18, hour: 9, calendar: seoul)
        let losAngelesNow = DateTestSupport.date(year: 2026, month: 11, day: 18, hour: 10, calendar: losAngeles)
        let november18 = CalendarDay(year: 2026, month: 11, day: 18)
        let store = PlanStore(modelContext: try PlanTestSupport.makeContext(), now: seoulNow, calendar: seoul)

        store.send(.appBecameActive(now: losAngelesNow, calendar: losAngeles))

        XCTAssertEqual(store.state.selectedDate, november18)
        XCTAssertEqual(store.state.today, november18)
        XCTAssertTrue(store.visibleDates.contains(store.state.selectedDate))
        XCTAssertTrue(store.isSelectedDateToday)
    }

    func testTimeZoneChangeKeepsSelectedDayEvenWhenTodayDiffers() throws {
        let seoul = DateTestSupport.calendar(in: "Asia/Seoul")
        let losAngeles = DateTestSupport.calendar(in: "America/Los_Angeles")
        // 서울 18일 08:00은 LA 기준 17일 15:00
        let now = DateTestSupport.date(year: 2026, month: 11, day: 18, hour: 8, calendar: seoul)
        let store = PlanStore(modelContext: try PlanTestSupport.makeContext(), now: now, calendar: seoul)

        store.send(.appBecameActive(now: now, calendar: losAngeles))

        XCTAssertEqual(store.state.selectedDate, CalendarDay(year: 2026, month: 11, day: 18))
        XCTAssertEqual(store.state.today, CalendarDay(year: 2026, month: 11, day: 17))
        XCTAssertTrue(store.visibleDates.contains(store.state.selectedDate))
        XCTAssertFalse(store.isSelectedDateToday)
    }

    func testInitialCountMatchesAllDateComponents() async throws {
        let context = try PlanTestSupport.makeContext()
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let today = CalendarDay(year: 2026, month: 7, day: 31)
        for date in [today, today,
                     CalendarDay(year: 2025, month: 7, day: 31),
                     CalendarDay(year: 2026, month: 8, day: 31),
                     CalendarDay(year: 2026, month: 7, day: 30)] {
            context.insert(PlanPayload(plan: Plan(planDate: date, title: "작업")))
        }
        try context.save()

        let store = PlanStore(modelContext: context, now: today.startDate(in: calendar), calendar: calendar)
        await store.planCountLoadTask?.value

        XCTAssertEqual(store.state.selectedDatePlanCount, 2)
        XCTAssertFalse(store.state.isPlanCountLoadFailed)
    }

    func testSelectingDateAndTodayRefreshesCount() async throws {
        let context = try PlanTestSupport.makeContext()
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let today = CalendarDay(year: 2026, month: 7, day: 31)
        let otherDate = CalendarDay(year: 2026, month: 8, day: 31)
        context.insert(PlanPayload(plan: Plan(planDate: today, title: "오늘 작업")))
        try context.save()
        let store = PlanStore(modelContext: context, now: today.startDate(in: calendar), calendar: calendar)
        await store.planCountLoadTask?.value
        XCTAssertEqual(store.state.selectedDatePlanCount, 1)

        store.send(.selectDate(otherDate))
        await store.planCountLoadTask?.value
        XCTAssertEqual(store.state.selectedDatePlanCount, 0)

        store.send(.selectToday)
        await store.planCountLoadTask?.value
        XCTAssertEqual(store.state.selectedDatePlanCount, 1)
        XCTAssertFalse(store.state.isPlanCountLoadFailed)
    }

    func testSamePlanDateHasSameCountAcrossTimeZones() async throws {
        let context = try PlanTestSupport.makeContext()
        let date = CalendarDay(year: 2026, month: 7, day: 31)
        context.insert(PlanPayload(plan: Plan(planDate: date, title: "작업")))
        try context.save()

        for timeZone in ["Asia/Seoul", "UTC"] {
            let calendar = DateTestSupport.calendar(in: timeZone)
            let store = PlanStore(modelContext: context, now: date.startDate(in: calendar), calendar: calendar)
            await store.planCountLoadTask?.value
            XCTAssertEqual(store.state.selectedDatePlanCount, 1)
        }
    }


    func testSavingPlanPersistsAndClosesSheet() async throws {
        let context = try PlanTestSupport.makeContext()
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let planDate = CalendarDay(year: 2026, month: 7, day: 31)
        let store = PlanStore(modelContext: context, now: planDate.startDate(in: calendar), calendar: calendar)
        let plan = Plan(planDate: planDate, title: "작업", timePeriod: .morning, startTime: PlanTime(hour: 8, minute: 30))
        store.send(.addPlanButtonTapped)

        store.send(.addPlan(plan))
        await store.planCountLoadTask?.value

        let saved = try XCTUnwrap(ModelContext(context.container).fetch(FetchDescriptor<PlanPayload>()).first)
        XCTAssertEqual(saved.toPlan(), plan)
        XCTAssertNil(store.state.addPlanTargetDate)
        XCTAssertFalse(store.state.isSaveFailed)
        XCTAssertEqual(store.state.selectedDatePlanCount, 1)
    }

    func testSaveFailureRollsBackAndKeepsSheetOpen() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("plans.store")
        do {
            let configuration = ModelConfiguration(url: url, cloudKitDatabase: .none)
            let container = try ModelContainer(for: PlanPayload.self, configurations: configuration)
            try container.mainContext.save()
        }
        let configuration = ModelConfiguration(url: url, allowsSave: false, cloudKitDatabase: .none)
        let container = try ModelContainer(for: PlanPayload.self, configurations: configuration)
        let context = ModelContext(container)
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let planDate = CalendarDay(year: 2026, month: 7, day: 31)
        let store = PlanStore(modelContext: context, now: planDate.startDate(in: calendar), calendar: calendar)
        await store.planCountLoadTask?.value
        store.send(.addPlanButtonTapped)

        store.send(.addPlan(Plan(planDate: planDate, title: "작업")))

        XCTAssertTrue(store.state.isSaveFailed)
        XCTAssertEqual(store.state.addPlanTargetDate, planDate)
        XCTAssertFalse(context.hasChanges)
        let savedPlans = try ModelContext(container).fetch(FetchDescriptor<PlanPayload>())
        XCTAssertTrue(savedPlans.isEmpty)
        XCTAssertEqual(store.state.selectedDatePlanCount, 0)
    }

}

private enum CountLoadError: Error {
    case failed
}
