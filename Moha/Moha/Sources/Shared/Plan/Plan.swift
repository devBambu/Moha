import Foundation
import SwiftData

@Model
final class Plan {
    var id: UUID = UUID()
    var title: String = ""
    var dayYear: Int = 0
    var dayMonth: Int = 0
    var dayDay: Int = 0
    // enum은 raw value로 저장해 저장 형식과 Predicate 호환성을 안정적으로 유지한다.
    var timePeriodRawValue: String = PlanTimePeriod.unspecified.rawValue
    var startHour: Int?
    var startMinute: Int?
    var priorityRawValue: String = PlanPriority.medium.rawValue
    var memo: String?
    var createdAt: Date = Date.now

    init(
        planDate: CalendarDay,
        title: String,
        timePeriod: PlanTimePeriod = .unspecified,
        startTime: PlanTime? = nil,
        priority: PlanPriority = .medium,
        memo: String? = nil,
        createdAt: Date = .now
    ) {
        self.title = title
        dayYear = planDate.year
        dayMonth = planDate.month
        dayDay = planDate.day
        timePeriodRawValue = timePeriod.rawValue
        startHour = startTime?.hour
        startMinute = startTime?.minute
        priorityRawValue = priority.rawValue
        self.memo = memo
        self.createdAt = createdAt
    }

    var planDate: CalendarDay {
        CalendarDay(year: dayYear, month: dayMonth, day: dayDay)
    }

    var timePeriod: PlanTimePeriod {
        get { PlanTimePeriod(rawValue: timePeriodRawValue) ?? .unspecified }
        set { timePeriodRawValue = newValue.rawValue }
    }

    var priority: PlanPriority {
        get { PlanPriority(rawValue: priorityRawValue) ?? .medium }
        set { priorityRawValue = newValue.rawValue }
    }

    var startTime: PlanTime? {
        get {
            guard let startHour, let startMinute else {
                return nil
            }
            return PlanTime(hour: startHour, minute: startMinute)
        }
        set {
            startHour = newValue?.hour
            startMinute = newValue?.minute
        }
    }
}
