import Foundation

enum DateWindow {
    static func weekDates(
        around day: CalendarDay, // 기준 날짜
        weeksBefore: Int = 1,
        weeksAfter: Int = 1,
        calendar: Calendar
    ) -> [CalendarDay] {
        precondition(weeksBefore >= 0 && weeksAfter >= 0) // 조건이 틀릴 경우 실행 중단
        
        var calendar = calendar
        calendar.firstWeekday = 2

        let currentWeekMonday = calendar.dateInterval(of: .weekOfYear, for: day.startDate(in: calendar))!.start
        let firstDate = calendar.startOfDay(
            for: calendar.date(byAdding: .weekOfYear, value: -weeksBefore, to: currentWeekMonday)!
        )
        let weekCount = weeksBefore + weeksAfter + 1

        return (0..<(weekCount * 7)).map { offset in
            CalendarDay(calendar.date(byAdding: .day, value: offset, to: firstDate)!, calendar: calendar)
        }
    }
}
