import XCTest
@testable import Moha

final class DateWindowTests: XCTestCase {
    func testWindowCrossesMonthAndYearWithMondayStart() {
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let day = CalendarDay(year: 2026, month: 1, day: 1)

        let dates = DateWindow.weekDates(
            around: day,
            weeksBefore: 1,
            weeksAfter: 1,
            calendar: calendar
        )

        XCTAssertEqual(dates.count, 21)
        XCTAssertEqual(dates.first, CalendarDay(year: 2025, month: 12, day: 22))
        XCTAssertEqual(dates[7], CalendarDay(year: 2025, month: 12, day: 29))
        XCTAssertEqual(dates.last, CalendarDay(year: 2026, month: 1, day: 11))
        XCTAssertEqual(calendar.component(.weekday, from: dates.first!.startDate(in: calendar)), 2)
    }

    func testSingleWeekWindowCanBeRequested() {
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let day = CalendarDay(year: 2026, month: 7, day: 31)

        let dates = DateWindow.weekDates(
            around: day,
            weeksBefore: 0,
            weeksAfter: 0,
            calendar: calendar
        )

        XCTAssertEqual(dates.count, 7)
        XCTAssertEqual(dates.first, CalendarDay(year: 2026, month: 7, day: 27))
        XCTAssertEqual(dates.last, CalendarDay(year: 2026, month: 8, day: 2))
    }

    func testSameDayProducesSameWindowInAnyTimeZone() {
        let seoul = DateTestSupport.calendar(in: "Asia/Seoul")
        let losAngeles = DateTestSupport.calendar(in: "America/Los_Angeles")
        let day = CalendarDay(year: 2026, month: 1, day: 5)

        let seoulDates = DateWindow.weekDates(
            around: day,
            weeksBefore: 1,
            weeksAfter: 1,
            calendar: seoul
        )
        let losAngelesDates = DateWindow.weekDates(
            around: day,
            weeksBefore: 1,
            weeksAfter: 1,
            calendar: losAngeles
        )

        XCTAssertEqual(seoulDates.first, CalendarDay(year: 2025, month: 12, day: 29))
        XCTAssertEqual(seoulDates, losAngelesDates)
    }

    func testDaysRemainConsecutiveAcrossDaylightSavingChange() {
        let calendar = DateTestSupport.calendar(in: "America/Los_Angeles")
        let day = CalendarDay(year: 2026, month: 3, day: 8)

        let dates = DateWindow.weekDates(
            around: day,
            weeksBefore: 1,
            weeksAfter: 1,
            calendar: calendar
        )

        XCTAssertEqual(dates.count, 21)
        for (current, next) in zip(dates, dates.dropFirst()) {
            let nextDate = calendar.date(byAdding: .day, value: 1, to: current.startDate(in: calendar))!
            XCTAssertEqual(next, CalendarDay(nextDate, calendar: calendar))
        }
        XCTAssertEqual(dates.first, CalendarDay(year: 2026, month: 2, day: 23))
        XCTAssertEqual(dates.last, CalendarDay(year: 2026, month: 3, day: 15))
    }
}
