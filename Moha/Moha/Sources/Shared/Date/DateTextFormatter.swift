import Foundation

enum DateTextFormatter {
    static func weekday(for day: CalendarDay, locale: Locale, calendar: Calendar) -> String {
        let weekday: Date.FormatStyle.Symbol.Weekday = locale.language.languageCode?.identifier == "ko"
            ? .narrow
            : .abbreviated

        return day.startDate(in: calendar).formatted(
            dateTime(locale: locale, calendar: calendar)
                .weekday(weekday)
        ).uppercased(with: locale)
    }

    static func day(for day: CalendarDay, locale: Locale, calendar: Calendar) -> String {
        day.startDate(in: calendar).formatted(
            dateTime(locale: locale, calendar: calendar)
                .day()
        )
    }

    static func selectedDate(for day: CalendarDay, locale: Locale, calendar: Calendar) -> String {
        let date = day.startDate(in: calendar)

        if locale.language.languageCode?.identifier == "ko" {
            return date.formatted(
                dateTime(locale: locale, calendar: calendar)
                    .month(.abbreviated)
                    .day()
                    .weekday(.wide)
            )
        }

        return date.formatted(
            dateTime(locale: locale, calendar: calendar)
                .month(.abbreviated)
                .day()
                .weekday(.abbreviated)
        )
    }

    static func yearMonth(for day: CalendarDay, locale: Locale, calendar: Calendar) -> String {
        day.startDate(in: calendar).formatted(
            dateTime(locale: locale, calendar: calendar)
                .year()
                .month(.wide)
        )
    }
    
    static func monthDay(for day: CalendarDay, locale: Locale, calendar: Calendar) -> String {
        day.startDate(in: calendar).formatted(
            dateTime(locale: locale, calendar: calendar)
                .month(.abbreviated)
                .day()
        )
    }
}

//MARK: PlanTime
extension DateTextFormatter {
    static func time24Hour(for date: Date, locale: Locale, calendar: Calendar) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.setLocalizedDateFormatFromTemplate("Hm")
        return formatter.string(from: date)
    }

    static func time(for date: Date, locale: Locale, calendar: Calendar) -> String {
        date.formatted(
            dateTime(locale: locale, calendar: calendar)
                .hour()
                .minute()
            )
    }
}

//MARK: Accessibility
extension DateTextFormatter {
    static func accessibilityLabel(for day: CalendarDay, locale: Locale, calendar: Calendar) -> String {
        day.startDate(in: calendar).formatted(
            dateTime(locale: locale, calendar: calendar)
                .month(.wide)
                .day()
                .weekday(.wide)
        )
    }
}

//MARK: Helper
extension DateTextFormatter {
    // FormatStyle의 기본 시간대는 시스템 시간대라, startDate(in:)를 만든 캘린더와 시간대가 다르면 하루 밀려 표시됨
    private static func dateTime(locale: Locale, calendar: Calendar) -> Date.FormatStyle {
        var style = Date.FormatStyle.dateTime.locale(locale) // 언어와 형식
        style.calendar = calendar // 달력 체계
        style.timeZone = calendar.timeZone // 시간대
        return style
    }
}
