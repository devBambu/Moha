import XCTest
@testable import Moha

final class CalendarDayTests: XCTestCase {
    func testSameInstantBelongsToDifferentDaysByTimeZone() {
        let seoul = DateTestSupport.calendar(in: "Asia/Seoul")
        let losAngeles = DateTestSupport.calendar(in: "America/Los_Angeles")
        let instant = DateTestSupport.date(year: 2026, month: 11, day: 18, calendar: seoul)

        XCTAssertEqual(CalendarDay(instant, calendar: seoul), CalendarDay(year: 2026, month: 11, day: 18))
        XCTAssertEqual(CalendarDay(instant, calendar: losAngeles), CalendarDay(year: 2026, month: 11, day: 17))
    }

    func testStartDateRoundTripsToSameDay() {
        let seoul = DateTestSupport.calendar(in: "Asia/Seoul")
        let day = CalendarDay(year: 2026, month: 11, day: 18)

        let startDate = day.startDate(in: seoul)

        XCTAssertEqual(startDate, DateTestSupport.date(year: 2026, month: 11, day: 18, calendar: seoul))
        XCTAssertEqual(CalendarDay(startDate, calendar: seoul), day)
    }

    func testStartDateRoundTripsOnDaylightSavingChange() {
        let losAngeles = DateTestSupport.calendar(in: "America/Los_Angeles")
        let day = CalendarDay(year: 2026, month: 3, day: 8)

        let startDate = day.startDate(in: losAngeles)

        XCTAssertEqual(startDate, losAngeles.startOfDay(for: startDate))
        XCTAssertEqual(CalendarDay(startDate, calendar: losAngeles), day)
    }

    func testNonGregorianCalendarProducesGregorianDay() {
        var buddhist = Calendar(identifier: .buddhist)
        buddhist.timeZone = TimeZone(identifier: "Asia/Seoul")!
        let seoul = DateTestSupport.calendar(in: "Asia/Seoul")
        let instant = DateTestSupport.date(year: 2026, month: 11, day: 18, hour: 12, calendar: seoul)

        let day = CalendarDay(instant, calendar: buddhist)

        XCTAssertEqual(day, CalendarDay(year: 2026, month: 11, day: 18))
        XCTAssertEqual(day.startDate(in: buddhist), day.startDate(in: seoul))
    }

    func testOrderingAcrossMonthAndYearBoundaries() {
        let lastDayOfYear = CalendarDay(year: 2025, month: 12, day: 31)
        let firstDayOfYear = CalendarDay(year: 2026, month: 1, day: 1)
        let lastDayOfJanuary = CalendarDay(year: 2026, month: 1, day: 31)
        let firstDayOfFebruary = CalendarDay(year: 2026, month: 2, day: 1)

        XCTAssertLessThan(lastDayOfYear, firstDayOfYear)
        XCTAssertLessThan(firstDayOfYear, lastDayOfJanuary)
        XCTAssertLessThan(lastDayOfJanuary, firstDayOfFebruary)
        XCTAssertEqual(
            [firstDayOfFebruary, lastDayOfYear, lastDayOfJanuary, firstDayOfYear].sorted(),
            [lastDayOfYear, firstDayOfYear, lastDayOfJanuary, firstDayOfFebruary]
        )
    }
}
