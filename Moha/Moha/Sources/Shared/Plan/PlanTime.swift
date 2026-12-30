import Foundation

nonisolated struct PlanTime: Hashable, Sendable, Comparable {
    let hour: Int
    let minute: Int

    // datePicker 표시용 Date 타입 변환 메서드
    func date(in calendar: Calendar) -> Date {
        calendar.date(
            from: DateComponents(
                year: 2001,
                month: 1,
                day: 1,
                hour: hour,
                minute: minute
            )
        ) ?? .now
    }

    static func < (lhs: PlanTime, rhs: PlanTime) -> Bool {
        if lhs.hour != rhs.hour {
            return lhs.hour < rhs.hour
        }
        return lhs.minute < rhs.minute
    }
}
