import XCTest
@testable import Moha

final class PlanDateTextTests: XCTestCase {
    func testKoreanDateLabels() {
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let day = CalendarDay(year: 2026, month: 7, day: 31)
        let locale = Locale(identifier: "ko_KR")

        XCTAssertEqual(PlanDateText.weekday(for: day, locale: locale, calendar: calendar), "금")
        XCTAssertEqual(PlanDateText.selectedDate(for: day, locale: locale, calendar: calendar), "7월 31일 금요일")
        XCTAssertEqual(PlanDateText.yearMonth(for: day, locale: locale, calendar: calendar), "2026년 7월")
        XCTAssertEqual(PlanDateText.accessibilityLabel(for: day, locale: locale, calendar: calendar), "7월 31일 금요일")

        let nextYear = CalendarDay(year: 2027, month: 1, day: 1)
        XCTAssertEqual(PlanDateText.selectedDate(for: nextYear, locale: locale, calendar: calendar), "1월 1일 금요일")
        XCTAssertEqual(PlanDateText.yearMonth(for: nextYear, locale: locale, calendar: calendar), "2027년 1월")
    }

    func testEnglishDateLabelsFollowLocale() {
        let calendar = DateTestSupport.calendar(in: "Asia/Seoul")
        let day = CalendarDay(year: 2026, month: 7, day: 31)
        let locale = Locale(identifier: "en_US")

        XCTAssertEqual(PlanDateText.weekday(for: day, locale: locale, calendar: calendar), "FRI")
        XCTAssertEqual(PlanDateText.day(for: day, locale: locale, calendar: calendar), "31")
        XCTAssertEqual(PlanDateText.selectedDate(for: day, locale: locale, calendar: calendar), "Fri, Jul 31")
        XCTAssertEqual(PlanDateText.yearMonth(for: day, locale: locale, calendar: calendar), "July 2026")
        XCTAssertEqual(PlanDateText.accessibilityLabel(for: day, locale: locale, calendar: calendar), "Friday, July 31")
    }

    func testLabelsKeepSameDayInAnyTimeZone() {
        let day = CalendarDay(year: 2026, month: 7, day: 31)
        let locale = Locale(identifier: "en_US")

        for timeZoneID in ["Asia/Seoul", "America/Los_Angeles", "Pacific/Kiritimati", "Pacific/Pago_Pago"] {
            let calendar = DateTestSupport.calendar(in: timeZoneID)

            XCTAssertEqual(PlanDateText.weekday(for: day, locale: locale, calendar: calendar), "FRI", timeZoneID)
            XCTAssertEqual(PlanDateText.day(for: day, locale: locale, calendar: calendar), "31", timeZoneID)
            XCTAssertEqual(PlanDateText.selectedDate(for: day, locale: locale, calendar: calendar), "Fri, Jul 31", timeZoneID)
            XCTAssertEqual(PlanDateText.accessibilityLabel(for: day, locale: locale, calendar: calendar), "Friday, July 31", timeZoneID)
        }
    }
}
