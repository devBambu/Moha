import XCTest
@testable import Moha

@MainActor
final class PlanStoreTests: XCTestCase {
    func testInitialStateSelectsTodayInProvidedTimeZone() {
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let utcCalendar = DateTestSupport.calendar(in: "UTC")
        let now = DateTestSupport.date(year: 2026, month: 7, day: 30, hour: 15, calendar: utcCalendar)
        let store = PlanStore(now: now, calendar: calendar)
        let expected = CalendarDay(year: 2026, month: 7, day: 31)

        XCTAssertEqual(store.state.selectedDate, expected)
        XCTAssertEqual(store.state.today, expected)
        XCTAssertEqual(store.state.windowAnchorDate, expected)
        XCTAssertEqual(store.visibleDates.count, 21)
        XCTAssertTrue(store.visibleDates.contains(expected))
    }

    func testSelectingDateWithinWindowPreservesWindowAnchor() {
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let today = DateTestSupport.date(year: 2026, month: 7, day: 31, calendar: calendar)
        let store = PlanStore(now: today, calendar: calendar)

        store.send(.selectDate(CalendarDay(year: 2026, month: 7, day: 27)))

        XCTAssertEqual(store.state.selectedDate, CalendarDay(year: 2026, month: 7, day: 27))
        XCTAssertEqual(store.state.windowAnchorDate, CalendarDay(year: 2026, month: 7, day: 31))
    }

    func testSelectingDateOutsideWindowRecentersOnItsWeek() {
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let today = DateTestSupport.date(year: 2026, month: 7, day: 31, calendar: calendar)
        let selectedDate = CalendarDay(year: 2026, month: 8, day: 31)
        let store = PlanStore(now: today, calendar: calendar)

        store.send(.selectDate(selectedDate))

        XCTAssertEqual(store.state.selectedDate, selectedDate)
        XCTAssertEqual(store.state.windowAnchorDate, selectedDate)
        XCTAssertEqual(store.visibleDates.first, CalendarDay(year: 2026, month: 8, day: 24))
        XCTAssertTrue(store.visibleDates.contains(selectedDate))
    }

    func testSelectTodaySelectsTodayAndKeepsWindowWhenTodayIsVisible() {
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let today = DateTestSupport.date(year: 2026, month: 7, day: 31, calendar: calendar)
        let store = PlanStore(now: today, calendar: calendar)
        store.send(.selectDate(CalendarDay(year: 2026, month: 7, day: 27)))

        store.send(.selectToday)

        XCTAssertEqual(store.state.selectedDate, CalendarDay(year: 2026, month: 7, day: 31))
        XCTAssertEqual(store.state.windowAnchorDate, CalendarDay(year: 2026, month: 7, day: 31))
    }

    func testSelectTodayRecentersWindowWhenTodayIsOutsideVisibleRange() {
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let today = DateTestSupport.date(year: 2026, month: 7, day: 31, calendar: calendar)
        let store = PlanStore(now: today, calendar: calendar)
        store.send(.selectDate(CalendarDay(year: 2026, month: 8, day: 31)))

        store.send(.selectToday)

        XCTAssertEqual(store.state.selectedDate, CalendarDay(year: 2026, month: 7, day: 31))
        XCTAssertEqual(store.state.windowAnchorDate, CalendarDay(year: 2026, month: 7, day: 31))
        XCTAssertTrue(store.visibleDates.contains(store.state.today))
    }

    func testAppBecameActiveUpdatesTodayAndKeepsSelectionAndWindow() {
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let today = DateTestSupport.date(year: 2026, month: 7, day: 31, calendar: calendar)
        let nextDay = DateTestSupport.date(year: 2026, month: 8, day: 1, hour: 10, calendar: calendar)
        let store = PlanStore(now: today, calendar: calendar)
        store.send(.selectDate(CalendarDay(year: 2026, month: 7, day: 27)))

        store.send(.appBecameActive(now: nextDay, calendar: calendar))

        XCTAssertEqual(store.state.today, CalendarDay(year: 2026, month: 8, day: 1))
        XCTAssertEqual(store.state.selectedDate, CalendarDay(year: 2026, month: 7, day: 27))
        XCTAssertEqual(store.state.windowAnchorDate, CalendarDay(year: 2026, month: 7, day: 31))
        XCTAssertFalse(store.isSelectedDateToday)
    }

    func testAppBecameActiveUsesUpdatedTimeZoneForTodayAndDateWindow() {
        let initialCalendar = DateTestSupport.calendar(in: "UTC")
        let currentCalendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let now = DateTestSupport.date(year: 2026, month: 11, day: 16, hour: 16, calendar: initialCalendar)
        let store = PlanStore(now: now, calendar: initialCalendar)

        store.send(.appBecameActive(now: now, calendar: currentCalendar))

        XCTAssertEqual(store.state.today, CalendarDay(year: 2026, month: 11, day: 17))
        XCTAssertEqual(store.visibleDates.count, 21)
        XCTAssertTrue(store.visibleDates.contains(store.state.today))
    }

    func testTimeZoneChangeKeepsSelectedDayVisibleAndSelected() {
        let seoul = DateTestSupport.calendar(in: "Asia/Seoul")
        let losAngeles = DateTestSupport.calendar(in: "America/Los_Angeles")
        let seoulNow = DateTestSupport.date(year: 2026, month: 11, day: 18, hour: 9, calendar: seoul)
        let losAngelesNow = DateTestSupport.date(year: 2026, month: 11, day: 18, hour: 10, calendar: losAngeles)
        let november18 = CalendarDay(year: 2026, month: 11, day: 18)
        let store = PlanStore(now: seoulNow, calendar: seoul)

        store.send(.appBecameActive(now: losAngelesNow, calendar: losAngeles))

        XCTAssertEqual(store.state.selectedDate, november18)
        XCTAssertEqual(store.state.today, november18)
        XCTAssertTrue(store.visibleDates.contains(store.state.selectedDate))
        XCTAssertTrue(store.isSelectedDateToday)
    }

    func testTimeZoneChangeKeepsSelectedDayEvenWhenTodayDiffers() {
        let seoul = DateTestSupport.calendar(in: "Asia/Seoul")
        let losAngeles = DateTestSupport.calendar(in: "America/Los_Angeles")
        // 서울 18일 08:00은 LA 기준 17일 15:00
        let now = DateTestSupport.date(year: 2026, month: 11, day: 18, hour: 8, calendar: seoul)
        let store = PlanStore(now: now, calendar: seoul)

        store.send(.appBecameActive(now: now, calendar: losAngeles))

        XCTAssertEqual(store.state.selectedDate, CalendarDay(year: 2026, month: 11, day: 18))
        XCTAssertEqual(store.state.today, CalendarDay(year: 2026, month: 11, day: 17))
        XCTAssertTrue(store.visibleDates.contains(store.state.selectedDate))
        XCTAssertFalse(store.isSelectedDateToday)
    }
}
