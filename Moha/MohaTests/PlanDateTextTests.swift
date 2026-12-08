import XCTest
@testable import Moha

final class PlanDateTextTests: XCTestCase {
    func testKoreanDateLabels() {
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let day = CalendarDay(year: 2026, month: 7, day: 31)
        let locale = Locale(identifier: "ko_KR")

        XCTAssertEqual(DateTextFormatter.weekday(for: day, locale: locale, calendar: calendar), "금")
        XCTAssertEqual(DateTextFormatter.selectedDate(for: day, locale: locale, calendar: calendar), "7월 31일 금요일")
        XCTAssertEqual(DateTextFormatter.yearMonth(for: day, locale: locale, calendar: calendar), "2026년 7월")
        XCTAssertEqual(DateTextFormatter.accessibilityLabel(for: day, locale: locale, calendar: calendar), "7월 31일 금요일")

        let nextYear = CalendarDay(year: 2027, month: 1, day: 1)
        XCTAssertEqual(DateTextFormatter.selectedDate(for: nextYear, locale: locale, calendar: calendar), "1월 1일 금요일")
        XCTAssertEqual(DateTextFormatter.yearMonth(for: nextYear, locale: locale, calendar: calendar), "2027년 1월")
    }

    func testEnglishDateLabelsFollowLocale() {
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let day = CalendarDay(year: 2026, month: 7, day: 31)
        let locale = Locale(identifier: "en_US")

        XCTAssertEqual(DateTextFormatter.weekday(for: day, locale: locale, calendar: calendar), "FRI")
        XCTAssertEqual(DateTextFormatter.day(for: day, locale: locale, calendar: calendar), "31")
        XCTAssertEqual(DateTextFormatter.selectedDate(for: day, locale: locale, calendar: calendar), "Fri, Jul 31")
        XCTAssertEqual(DateTextFormatter.yearMonth(for: day, locale: locale, calendar: calendar), "July 2026")
        XCTAssertEqual(DateTextFormatter.accessibilityLabel(for: day, locale: locale, calendar: calendar), "Friday, July 31")
    }

    func testLabelsKeepSameDayInAnyTimeZone() {
        let day = CalendarDay(year: 2026, month: 7, day: 31)
        let locale = Locale(identifier: "en_US")

        for timeZoneID in ["Asia/Seoul", "America/Los_Angeles", "Pacific/Kiritimati", "Pacific/Pago_Pago"] {
            let calendar = DateTestSupport.calendar(in: timeZoneID)

            XCTAssertEqual(DateTextFormatter.weekday(for: day, locale: locale, calendar: calendar), "FRI", timeZoneID)
            XCTAssertEqual(DateTextFormatter.day(for: day, locale: locale, calendar: calendar), "31", timeZoneID)
            XCTAssertEqual(DateTextFormatter.selectedDate(for: day, locale: locale, calendar: calendar), "Fri, Jul 31", timeZoneID)
            XCTAssertEqual(DateTextFormatter.accessibilityLabel(for: day, locale: locale, calendar: calendar), "Friday, July 31", timeZoneID)
        }
    }
}
