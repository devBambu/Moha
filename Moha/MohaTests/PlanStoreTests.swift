import Observation
import SwiftData
import XCTest
@testable import Moha

@MainActor
final class PlanStoreTests: XCTestCase {
    func testInitializationDoesNotStartPlansLoad() async throws {
        let dataActor = try await PlanDataActor.make(isStoredInMemoryOnly: true)
        let store = PlanStore(dataActor: dataActor)

        XCTAssertNil(store.plansLoadTask)
        XCTAssertTrue(store.state.selectedDatePlans.isEmpty)
    }

    func testViewAppearedStartsPlansLoadOnlyOnce() async throws {
        let dataActor = try await PlanDataActor.make(isStoredInMemoryOnly: true)
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let date = CalendarDay(year: 2026, month: 7, day: 31)
        let plan = Plan(planDate: date, title: "작업")
        try await dataActor.save(plan)
        let store = PlanStore(dataActor: dataActor, now: date.startDate(in: calendar), calendar: calendar)

        store.send(.viewAppeared)
        let firstTask = try XCTUnwrap(store.plansLoadTask)
        store.send(.viewAppeared)
        XCTAssertFalse(firstTask.isCancelled)
        await firstTask.value
        XCTAssertEqual(store.state.selectedDatePlans, [plan])

        store.send(.viewAppeared)
        XCTAssertFalse(store.state.isPlansLoading)
        XCTAssertEqual(store.state.selectedDatePlans, [plan])
    }

    func testSelectingDateClearsPreviousPlansWhileLoading() async throws {
        let context = try PlanTestSupport.makeContext()
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let today = CalendarDay(year: 2026, month: 7, day: 31)
        let tomorrow = CalendarDay(year: 2026, month: 8, day: 1)
        context.insert(PlanPayload(plan: Plan(planDate: today, title: "오늘 작업")))
        context.insert(PlanPayload(plan: Plan(planDate: tomorrow, title: "내일 작업")))
        try context.save()

        let store = PlanStore(dataActor: await PlanTestSupport.makeDataActor(container: context.container), now: today.startDate(in: calendar), calendar: calendar)
        store.send(.viewAppeared)
        XCTAssertTrue(store.state.isPlansLoading)
        await store.plansLoadTask?.value
        XCTAssertFalse(store.state.isPlansLoading)
        XCTAssertEqual(store.state.selectedDatePlans.map(\.title), ["오늘 작업"])

        store.send(.selectDate(tomorrow))
        XCTAssertTrue(store.state.isPlansLoading)
        XCTAssertTrue(store.state.selectedDatePlans.isEmpty)
        XCTAssertEqual(store.totalPlanCount, 0)

        await store.plansLoadTask?.value
        XCTAssertFalse(store.state.isPlansLoading)
        XCTAssertEqual(store.state.selectedDatePlans.map(\.title), ["내일 작업"])
    }

    func testChangingDateCancelsPendingPlansLoad() async throws {
        let context = try PlanTestSupport.makeContext()
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let today = CalendarDay(year: 2026, month: 7, day: 31)
        let otherDate = CalendarDay(year: 2026, month: 8, day: 1)
        context.insert(PlanPayload(plan: Plan(planDate: otherDate, title: "작업")))
        try context.save()
        let store = PlanStore(dataActor: await PlanTestSupport.makeDataActor(container: context.container), now: today.startDate(in: calendar), calendar: calendar)
        store.send(.viewAppeared)
        let previousTask = try XCTUnwrap(store.plansLoadTask)

        store.send(.selectDate(otherDate))
        await store.plansLoadTask?.value
        await previousTask.value

        XCTAssertTrue(previousTask.isCancelled)
        XCTAssertEqual(store.state.selectedDate, otherDate)
        XCTAssertEqual(store.totalPlanCount, 1)
        XCTAssertFalse(store.state.isPlansLoadFailed)
    }

    func testInitialStateSelectsTodayInProvidedTimeZone() async throws {
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let utcCalendar = DateTestSupport.calendar(in: "UTC")
        let now = DateTestSupport.date(year: 2026, month: 7, day: 30, hour: 15, calendar: utcCalendar)
        let store = PlanStore(dataActor: try await PlanDataActor.make(isStoredInMemoryOnly: true), now: now, calendar: calendar)
        store.send(.viewAppeared)
        let expected = CalendarDay(year: 2026, month: 7, day: 31)

        XCTAssertEqual(store.state.selectedDate, expected)
        XCTAssertEqual(store.state.today, expected)
        XCTAssertEqual(store.state.windowAnchorDate, expected)
        XCTAssertEqual(store.visibleDates.count, 21)
        XCTAssertTrue(store.visibleDates.contains(expected))
    }

    func testSelectingDateWithinWindowPreservesWindowAnchor() async throws {
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let today = DateTestSupport.date(year: 2026, month: 7, day: 31, calendar: calendar)
        let store = PlanStore(dataActor: try await PlanDataActor.make(isStoredInMemoryOnly: true), now: today, calendar: calendar)
        store.send(.viewAppeared)

        store.send(.selectDate(CalendarDay(year: 2026, month: 7, day: 27)))

        XCTAssertEqual(store.state.selectedDate, CalendarDay(year: 2026, month: 7, day: 27))
        XCTAssertEqual(store.state.windowAnchorDate, CalendarDay(year: 2026, month: 7, day: 31))
    }

    func testSelectingDateOutsideWindowRecentersOnItsWeek() async throws {
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let today = DateTestSupport.date(year: 2026, month: 7, day: 31, calendar: calendar)
        let selectedDate = CalendarDay(year: 2026, month: 8, day: 31)
        let store = PlanStore(dataActor: try await PlanDataActor.make(isStoredInMemoryOnly: true), now: today, calendar: calendar)
        store.send(.viewAppeared)

        store.send(.selectDate(selectedDate))

        XCTAssertEqual(store.state.selectedDate, selectedDate)
        XCTAssertEqual(store.state.windowAnchorDate, selectedDate)
        XCTAssertEqual(store.visibleDates.first, CalendarDay(year: 2026, month: 8, day: 24))
        XCTAssertTrue(store.visibleDates.contains(selectedDate))
    }

    func testSelectTodaySelectsTodayAndKeepsWindowWhenTodayIsVisible() async throws {
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let today = DateTestSupport.date(year: 2026, month: 7, day: 31, calendar: calendar)
        let store = PlanStore(dataActor: try await PlanDataActor.make(isStoredInMemoryOnly: true), now: today, calendar: calendar)
        store.send(.viewAppeared)
        store.send(.selectDate(CalendarDay(year: 2026, month: 7, day: 27)))

        store.send(.selectToday)

        XCTAssertEqual(store.state.selectedDate, CalendarDay(year: 2026, month: 7, day: 31))
        XCTAssertEqual(store.state.windowAnchorDate, CalendarDay(year: 2026, month: 7, day: 31))
    }

    func testSelectTodayRecentersWindowWhenTodayIsOutsideVisibleRange() async throws {
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let today = DateTestSupport.date(year: 2026, month: 7, day: 31, calendar: calendar)
        let store = PlanStore(dataActor: try await PlanDataActor.make(isStoredInMemoryOnly: true), now: today, calendar: calendar)
        store.send(.viewAppeared)
        store.send(.selectDate(CalendarDay(year: 2026, month: 8, day: 31)))

        store.send(.selectToday)

        XCTAssertEqual(store.state.selectedDate, CalendarDay(year: 2026, month: 7, day: 31))
        XCTAssertEqual(store.state.windowAnchorDate, CalendarDay(year: 2026, month: 7, day: 31))
        XCTAssertTrue(store.visibleDates.contains(store.state.today))
    }

    func testAppBecameActiveUpdatesTodayAndKeepsSelectionAndWindow() async throws {
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let today = DateTestSupport.date(year: 2026, month: 7, day: 31, calendar: calendar)
        let nextDay = DateTestSupport.date(year: 2026, month: 8, day: 1, hour: 10, calendar: calendar)
        let store = PlanStore(dataActor: try await PlanDataActor.make(isStoredInMemoryOnly: true), now: today, calendar: calendar)
        store.send(.viewAppeared)
        store.send(.selectDate(CalendarDay(year: 2026, month: 7, day: 27)))

        store.send(.appBecameActive(now: nextDay, calendar: calendar))

        XCTAssertEqual(store.state.today, CalendarDay(year: 2026, month: 8, day: 1))
        XCTAssertEqual(store.state.selectedDate, CalendarDay(year: 2026, month: 7, day: 27))
        XCTAssertEqual(store.state.windowAnchorDate, CalendarDay(year: 2026, month: 7, day: 31))
        XCTAssertFalse(store.isSelectedDateToday)
    }

    func testAppBecameActiveUsesUpdatedTimeZoneForTodayAndDateWindow() async throws {
        let initialCalendar = DateTestSupport.calendar(in: "UTC")
        let currentCalendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let now = DateTestSupport.date(year: 2026, month: 11, day: 16, hour: 16, calendar: initialCalendar)
        let store = PlanStore(dataActor: try await PlanDataActor.make(isStoredInMemoryOnly: true), now: now, calendar: initialCalendar)
        store.send(.viewAppeared)

        store.send(.appBecameActive(now: now, calendar: currentCalendar))

        XCTAssertEqual(store.state.today, CalendarDay(year: 2026, month: 11, day: 17))
        XCTAssertEqual(store.visibleDates.count, 21)
        XCTAssertTrue(store.visibleDates.contains(store.state.today))
    }

    func testTimeZoneChangeKeepsSelectedDayVisibleAndSelected() async throws {
        let seoul = DateTestSupport.calendar(in: "Asia/Seoul")
        let losAngeles = DateTestSupport.calendar(in: "America/Los_Angeles")
        let seoulNow = DateTestSupport.date(year: 2026, month: 11, day: 18, hour: 9, calendar: seoul)
        let losAngelesNow = DateTestSupport.date(year: 2026, month: 11, day: 18, hour: 10, calendar: losAngeles)
        let november18 = CalendarDay(year: 2026, month: 11, day: 18)
        let store = PlanStore(dataActor: try await PlanDataActor.make(isStoredInMemoryOnly: true), now: seoulNow, calendar: seoul)
        store.send(.viewAppeared)

        store.send(.appBecameActive(now: losAngelesNow, calendar: losAngeles))

        XCTAssertEqual(store.state.selectedDate, november18)
        XCTAssertEqual(store.state.today, november18)
        XCTAssertTrue(store.visibleDates.contains(store.state.selectedDate))
        XCTAssertTrue(store.isSelectedDateToday)
    }

    func testTimeZoneChangeKeepsSelectedDayEvenWhenTodayDiffers() async throws {
        let seoul = DateTestSupport.calendar(in: "Asia/Seoul")
        let losAngeles = DateTestSupport.calendar(in: "America/Los_Angeles")
        // 서울 18일 08:00은 LA 기준 17일 15:00
        let now = DateTestSupport.date(year: 2026, month: 11, day: 18, hour: 8, calendar: seoul)
        let store = PlanStore(dataActor: try await PlanDataActor.make(isStoredInMemoryOnly: true), now: now, calendar: seoul)
        store.send(.viewAppeared)

        store.send(.appBecameActive(now: now, calendar: losAngeles))

        XCTAssertEqual(store.state.selectedDate, CalendarDay(year: 2026, month: 11, day: 18))
        XCTAssertEqual(store.state.today, CalendarDay(year: 2026, month: 11, day: 17))
        XCTAssertTrue(store.visibleDates.contains(store.state.selectedDate))
        XCTAssertFalse(store.isSelectedDateToday)
    }

    func testInitialPlansMatchAllDateComponents() async throws {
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

        let store = PlanStore(dataActor: await PlanTestSupport.makeDataActor(container: context.container), now: today.startDate(in: calendar), calendar: calendar)
        store.send(.viewAppeared)
        await store.plansLoadTask?.value

        XCTAssertEqual(store.totalPlanCount, 2)
        XCTAssertFalse(store.state.isPlansLoadFailed)
    }

    func testLoadedPlansPreserveValuesForSelectedDate() async throws {
        let context = try PlanTestSupport.makeContext()
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let date = CalendarDay(year: 2026, month: 7, day: 31)
        let plan = Plan(
            planDate: date,
            title: "자료 조사",
            timePeriod: .morning,
            startTime: PlanTime(hour: 9, minute: 30),
            priority: .high,
            memo: "자료 정리"
        )
        context.insert(PlanPayload(plan: plan))
        context.insert(PlanPayload(plan: Plan(planDate: CalendarDay(year: 2026, month: 8, day: 1), title: "다른 날짜")))
        try context.save()

        let store = PlanStore(dataActor: await PlanTestSupport.makeDataActor(container: context.container), now: date.startDate(in: calendar), calendar: calendar)
        store.send(.viewAppeared)
        await store.plansLoadTask?.value

        XCTAssertEqual(store.state.selectedDatePlans, [plan])
        XCTAssertFalse(store.state.isPlansLoadFailed)
    }

    func testPlanSectionsFollowTimePeriodOrderAndOmitEmptyPeriods() async throws {
        let context = try PlanTestSupport.makeContext()
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let date = CalendarDay(year: 2026, month: 7, day: 31)
        for period in [PlanTimePeriod.unspecified, .evening, .afternoon, .morning] {
            context.insert(PlanPayload(plan: Plan(planDate: date, title: period.rawValue, timePeriod: period)))
        }
        try context.save()
        let store = PlanStore(dataActor: await PlanTestSupport.makeDataActor(container: context.container), now: date.startDate(in: calendar), calendar: calendar)
        store.send(.viewAppeared)
        await store.plansLoadTask?.value

        XCTAssertEqual(store.planSections.map(\.timePeriod), [.morning, .afternoon, .evening, .unspecified])

        store.send(.selectDate(CalendarDay(year: 2026, month: 8, day: 1)))
        await store.plansLoadTask?.value
        XCTAssertTrue(store.planSections.isEmpty)

        let otherDate = CalendarDay(year: 2026, month: 8, day: 2)
        context.insert(PlanPayload(plan: Plan(planDate: otherDate, title: "오전", timePeriod: .morning)))
        try context.save()
        store.send(.selectDate(otherDate))
        await store.plansLoadTask?.value
        XCTAssertEqual(store.planSections.map(\.timePeriod), [.morning])
    }

    func testPlansInSectionSortByTimeThenCreationDateThenID() async throws {
        let context = try PlanTestSupport.makeContext()
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let date = CalendarDay(year: 2026, month: 7, day: 31)
        let created = Date(timeIntervalSince1970: 1_700_000_000)
        let earlier = Plan(planDate: date, title: "이른 시각", timePeriod: .morning,
                           startTime: PlanTime(hour: 8, minute: 30), createdAt: created)
        let first = Plan(id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!,
                         planDate: date, title: "첫 번째", timePeriod: .morning,
                         startTime: PlanTime(hour: 9, minute: 0), createdAt: created)
        let second = Plan(id: UUID(uuidString: "00000000-0000-0000-0000-000000000002")!,
                          planDate: date, title: "두 번째", timePeriod: .morning,
                          startTime: PlanTime(hour: 9, minute: 0), createdAt: created)
        let later = Plan(planDate: date, title: "나중 생성", timePeriod: .morning,
                         startTime: PlanTime(hour: 9, minute: 0), createdAt: created.addingTimeInterval(1))
        let untimed = Plan(planDate: date, title: "시각 없음", timePeriod: .morning, createdAt: created)
        for plan in [untimed, later, second, first, earlier] {
            context.insert(PlanPayload(plan: plan))
        }
        try context.save()
        let store = PlanStore(dataActor: await PlanTestSupport.makeDataActor(container: context.container), now: date.startDate(in: calendar), calendar: calendar)
        store.send(.viewAppeared)
        await store.plansLoadTask?.value

        XCTAssertEqual(store.planSections.first?.plans, [earlier, first, second, later, untimed])
    }

    func testSelectingDateAndTodayRefreshesPlans() async throws {
        let context = try PlanTestSupport.makeContext()
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let today = CalendarDay(year: 2026, month: 7, day: 31)
        let otherDate = CalendarDay(year: 2026, month: 8, day: 31)
        context.insert(PlanPayload(plan: Plan(planDate: today, title: "오늘 작업")))
        try context.save()
        let store = PlanStore(dataActor: await PlanTestSupport.makeDataActor(container: context.container), now: today.startDate(in: calendar), calendar: calendar)
        store.send(.viewAppeared)
        await store.plansLoadTask?.value
        XCTAssertEqual(store.totalPlanCount, 1)

        store.send(.selectDate(otherDate))
        await store.plansLoadTask?.value
        XCTAssertEqual(store.totalPlanCount, 0)

        store.send(.selectToday)
        await store.plansLoadTask?.value
        XCTAssertEqual(store.totalPlanCount, 1)
        XCTAssertFalse(store.state.isPlansLoadFailed)
    }

    func testSamePlanDateHasSamePlansAcrossTimeZones() async throws {
        let context = try PlanTestSupport.makeContext()
        let date = CalendarDay(year: 2026, month: 7, day: 31)
        context.insert(PlanPayload(plan: Plan(planDate: date, title: "작업")))
        try context.save()

        for timeZone in ["Asia/Seoul", "UTC"] {
            let calendar = DateTestSupport.calendar(in: timeZone)
            let store = PlanStore(dataActor: await PlanTestSupport.makeDataActor(container: context.container), now: date.startDate(in: calendar), calendar: calendar)
            store.send(.viewAppeared)
            await store.plansLoadTask?.value
            XCTAssertEqual(store.totalPlanCount, 1)
        }
    }


    func testSavingPlanPersistsAndClosesSheet() async throws {
        let context = try PlanTestSupport.makeContext()
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let planDate = CalendarDay(year: 2026, month: 7, day: 31)
        let store = PlanStore(dataActor: await PlanTestSupport.makeDataActor(container: context.container), now: planDate.startDate(in: calendar), calendar: calendar)
        store.send(.viewAppeared)
        let plan = Plan(planDate: planDate, title: "작업", timePeriod: .morning, startTime: PlanTime(hour: 8, minute: 30))
        store.send(.addPlanButtonTapped)

        let refresh = expectPlansRefresh(in: store)
        store.send(.addPlan(plan))
        await store.planSaveTask?.value
        await fulfillment(of: [refresh], timeout: 2)
        await store.plansLoadTask?.value

        XCTAssertFalse(store.state.isSavingPlan)
        let saved = try XCTUnwrap(ModelContext(context.container).fetch(FetchDescriptor<PlanPayload>()).first)
        XCTAssertEqual(saved.toPlan(), plan)
        XCTAssertNil(store.state.addPlanTargetDate)
        XCTAssertFalse(store.state.isSaveFailed)
        XCTAssertEqual(store.totalPlanCount, 1)
    }

    func testSavingRefreshesAnotherStoreOnlyIfItShowsTheChangedDate() async throws {
        let context = try PlanTestSupport.makeContext()
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let date = CalendarDay(year: 2026, month: 7, day: 31)
        let otherDate = CalendarDay(year: 2026, month: 8, day: 1)
        let now = date.startDate(in: calendar)
        let dataActor = await PlanTestSupport.makeDataActor(container: context.container)
        let firstStore = PlanStore(dataActor: dataActor, now: now, calendar: calendar)
        firstStore.send(.viewAppeared)
        let secondStore = PlanStore(
            dataActor: dataActor,
            now: now,
            calendar: calendar
        )
        secondStore.send(.viewAppeared)
        let thirdStore = PlanStore(
            dataActor: dataActor,
            now: otherDate.startDate(in: calendar),
            calendar: calendar
        )
        thirdStore.send(.viewAppeared)
        await firstStore.plansLoadTask?.value
        await secondStore.plansLoadTask?.value
        await thirdStore.plansLoadTask?.value
        XCTAssertEqual(secondStore.totalPlanCount, 0)
        let refresh = expectPlansRefresh(in: secondStore)
        let unexpectedRefresh = expectPlansRefresh(in: thirdStore)
        unexpectedRefresh.isInverted = true

        firstStore.send(.addPlanButtonTapped)
        firstStore.send(.addPlan(Plan(planDate: date, title: "작업")))

        await firstStore.planSaveTask?.value
        await fulfillment(of: [refresh], timeout: 2)
        await secondStore.plansLoadTask?.value
        XCTAssertEqual(secondStore.state.selectedDate, date)
        XCTAssertEqual(secondStore.totalPlanCount, 1)
        await fulfillment(of: [unexpectedRefresh], timeout: 0.25)
        XCTAssertEqual(thirdStore.state.selectedDate, otherDate)
        XCTAssertEqual(thirdStore.totalPlanCount, 0)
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
        let dataActor = await PlanTestSupport.makeDataActor(container: container)
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let planDate = CalendarDay(year: 2026, month: 7, day: 31)
        let store = PlanStore(dataActor: dataActor, now: planDate.startDate(in: calendar), calendar: calendar)
        store.send(.viewAppeared)
        await store.plansLoadTask?.value
        store.send(.addPlanButtonTapped)

        store.send(.addPlan(Plan(planDate: planDate, title: "작업")))
        await store.planSaveTask?.value

        XCTAssertTrue(store.state.isSaveFailed)
        XCTAssertFalse(store.state.isSavingPlan)
        XCTAssertEqual(store.state.addPlanTargetDate, planDate)
        let plansInActor = try await dataActor.fetchPlans(on: planDate)
        XCTAssertTrue(plansInActor.isEmpty)
        let savedPlans = try ModelContext(container).fetch(FetchDescriptor<PlanPayload>())
        XCTAssertTrue(savedPlans.isEmpty)
        XCTAssertEqual(store.totalPlanCount, 0)
    }

    func testSavingIgnoresDuplicateSubmissionWhilePending() async throws {
        let dataActor = try await PlanDataActor.make(isStoredInMemoryOnly: true)
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let date = CalendarDay(year: 2026, month: 7, day: 31)
        let store = PlanStore(dataActor: dataActor, now: date.startDate(in: calendar), calendar: calendar)
        store.send(.viewAppeared)
        let plan = Plan(planDate: date, title: "작업")
        store.send(.addPlanButtonTapped)

        store.send(.addPlan(plan))
        XCTAssertTrue(store.state.isSavingPlan)
        store.send(.addPlan(plan))
        await store.planSaveTask?.value

        let plans = try await dataActor.fetchPlans(on: date)
        XCTAssertEqual(plans, [plan])
        XCTAssertFalse(store.state.isSavingPlan)
        XCTAssertNil(store.state.addPlanTargetDate)
    }

    func testLoadingMorePlansKeepsTotalCountAndIgnoresDuplicateRequests() async throws {
        let dataActor = try await PlanDataActor.make(isStoredInMemoryOnly: true)
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let date = CalendarDay(year: 2026, month: 7, day: 31)
        for index in 0..<25 {
            try await dataActor.save(Plan(planDate: date, title: "작업 \(index)"))
        }
        let store = PlanStore(dataActor: dataActor, now: date.startDate(in: calendar), calendar: calendar)
        store.send(.viewAppeared)
        await store.plansLoadTask?.value
        XCTAssertEqual(store.state.selectedDatePlans.count, 20)
        XCTAssertEqual(store.totalPlanCount, 25)
        XCTAssertTrue(store.canLoadMorePlans)
        let loadedPlans = store.state.selectedDatePlans
        let loadedSections = store.planSections

        store.send(.loadMorePlans)
        let nextTask = try XCTUnwrap(store.plansLoadTask)
        store.send(.loadMorePlans)
        XCTAssertFalse(nextTask.isCancelled)
        XCTAssertTrue(store.state.isPlansLoading)
        XCTAssertFalse(store.state.isPlansLoadFailed)
        XCTAssertEqual(store.state.selectedDatePlans, loadedPlans)
        XCTAssertEqual(store.planSections, loadedSections)
        XCTAssertEqual(store.totalPlanCount, 25)
        await nextTask.value

        XCTAssertEqual(store.state.selectedDatePlans.count, 25)
        XCTAssertEqual(Set(store.state.selectedDatePlans.map(\.id)).count, 25)
        XCTAssertEqual(store.totalPlanCount, 25)
        XCTAssertFalse(store.canLoadMorePlans)
        XCTAssertFalse(store.state.isPlansLoading)
        XCTAssertFalse(store.state.isPlansLoadFailed)
    }

    func testLoadingMorePlansRefreshesFromFirstPageWhenCountChanges() async throws {
        let dataActor = try await PlanDataActor.make(isStoredInMemoryOnly: true)
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let date = CalendarDay(year: 2026, month: 7, day: 31)
        for index in 0..<21 {
            try await dataActor.save(Plan(planDate: date, title: "작업 \(index)"))
        }
        let store = PlanStore(dataActor: dataActor, now: date.startDate(in: calendar), calendar: calendar)
        store.send(.viewAppeared)
        await store.plansLoadTask?.value
        XCTAssertEqual(store.state.selectedDatePlans.count, 20)
        XCTAssertEqual(store.totalPlanCount, 21)
        let addedPlan = Plan(planDate: date, title: "앞에 추가한 작업", timePeriod: .morning)
        try await dataActor.save(addedPlan)

        store.send(.loadMorePlans)
        let nextPageTask = try XCTUnwrap(store.plansLoadTask)
        await nextPageTask.value
        // 개수 변경을 감지한 작업이 새로 등록한 첫 페이지 조회까지 기다린다.
        await store.plansLoadTask?.value

        XCTAssertEqual(store.state.selectedDatePlans.first, addedPlan)
        XCTAssertEqual(store.state.selectedDatePlans.count, 20)
        XCTAssertEqual(store.totalPlanCount, 22)
        XCTAssertTrue(store.canLoadMorePlans)
        XCTAssertFalse(store.state.isPlansLoading)

        store.send(.loadMorePlans)
        await store.plansLoadTask?.value

        XCTAssertEqual(store.state.selectedDatePlans.count, 22)
        XCTAssertEqual(Set(store.state.selectedDatePlans.map(\.id)).count, 22)
        XCTAssertEqual(store.totalPlanCount, 22)
        XCTAssertFalse(store.canLoadMorePlans)
        XCTAssertFalse(store.state.isPlansLoadFailed)
    }

    func testLoadingMorePlansIsIgnoredDuringInitialLoad() async throws {
        let dataActor = try await PlanDataActor.make(isStoredInMemoryOnly: true)
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let date = CalendarDay(year: 2026, month: 7, day: 31)
        for index in 0..<21 {
            try await dataActor.save(Plan(planDate: date, title: "작업 \(index)"))
        }
        let store = PlanStore(dataActor: dataActor, now: date.startDate(in: calendar), calendar: calendar)
        store.send(.viewAppeared)
        let initialTask = try XCTUnwrap(store.plansLoadTask)

        store.send(.loadMorePlans)
        XCTAssertTrue(store.state.isPlansLoading)
        XCTAssertTrue(store.state.selectedDatePlans.isEmpty)
        XCTAssertFalse(initialTask.isCancelled)
        await initialTask.value

        XCTAssertEqual(store.state.selectedDatePlans.count, 20)
        XCTAssertEqual(store.totalPlanCount, 21)
        XCTAssertTrue(store.canLoadMorePlans)
        XCTAssertFalse(store.state.isPlansLoading)
    }

    func testChangingDateCancelsPendingNextPage() async throws {
        let dataActor = try await PlanDataActor.make(isStoredInMemoryOnly: true)
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let date = CalendarDay(year: 2026, month: 7, day: 31)
        let otherDate = CalendarDay(year: 2026, month: 8, day: 1)
        for index in 0..<21 {
            try await dataActor.save(Plan(planDate: date, title: "작업 \(index)"))
        }
        let otherPlan = Plan(planDate: otherDate, title: "다른 날짜")
        try await dataActor.save(otherPlan)
        let store = PlanStore(dataActor: dataActor, now: date.startDate(in: calendar), calendar: calendar)
        store.send(.viewAppeared)
        await store.plansLoadTask?.value

        store.send(.loadMorePlans)
        let nextTask = try XCTUnwrap(store.plansLoadTask)
        store.send(.selectDate(otherDate))
        XCTAssertTrue(store.state.isPlansLoading)
        XCTAssertFalse(store.state.isPlansLoadFailed)
        XCTAssertTrue(store.state.selectedDatePlans.isEmpty)
        XCTAssertEqual(store.totalPlanCount, 0)
        await store.plansLoadTask?.value
        await nextTask.value

        XCTAssertTrue(nextTask.isCancelled)
        XCTAssertEqual(store.state.selectedDatePlans, [otherPlan])
        XCTAssertEqual(store.totalPlanCount, 1)
        XCTAssertFalse(store.state.isPlansLoading)
        XCTAssertFalse(store.state.isPlansLoadFailed)
        XCTAssertFalse(store.canLoadMorePlans)
    }

    private func expectPlansRefresh(in store: PlanStore) -> XCTestExpectation {
        let refresh = expectation(description: "계획 목록 조회 갱신")
        withObservationTracking {
            _ = store.totalPlanCount
        } onChange: {
            refresh.fulfill()
        }
        return refresh
    }

}
