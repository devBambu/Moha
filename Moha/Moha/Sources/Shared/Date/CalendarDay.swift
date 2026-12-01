import Foundation

// 프로젝트 기본 격리가 MainActor라, 순수 값 타입의 Equatable·Comparable 준수가 메인 액터에 묶이지 않도록 nonisolated로 선언
nonisolated struct CalendarDay: Hashable, Comparable, Sendable {
    let year: Int
    let month: Int
    let day: Int

    init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    init(_ date: Date, calendar: Calendar) {
        let components = Self.gregorian(in: calendar.timeZone)
            .dateComponents([.year, .month, .day], from: date)
        self.init(year: components.year!, month: components.month!, day: components.day!)
    }

    func startDate(in calendar: Calendar) -> Date {
        Self.gregorian(in: calendar.timeZone)
            .date(from: DateComponents(year: year, month: month, day: day))!
    }

    static func < (lhs: CalendarDay, rhs: CalendarDay) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }
}

nonisolated extension CalendarDay {
    // 사용자 캘린더가 불기·일본력 등이어도 같은 날이 같은 값이 되도록, 연·월·일은 항상 그레고리력 기준으로 저장하고 시간대만 따름
    private static func gregorian(in timeZone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }
}
