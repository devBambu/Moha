import Foundation
import SwiftData

@Model
final class PlanPayload {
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

    init(plan: Plan) {
        id = plan.id
        title = plan.title
        dayYear = plan.planDate.year
        dayMonth = plan.planDate.month
        dayDay = plan.planDate.day
        timePeriodRawValue = plan.timePeriod.rawValue
        startHour = plan.startTime?.hour
        startMinute = plan.startTime?.minute
        priorityRawValue = plan.priority.rawValue
        memo = plan.memo
        createdAt = plan.createdAt
    }

    func toPlan() -> Plan {
        let startTime: PlanTime?
        if let startHour, let startMinute {
            startTime = PlanTime(hour: startHour, minute: startMinute)
        } else {
            startTime = nil
        }

        return Plan(
            id: id,
            planDate: CalendarDay(year: dayYear, month: dayMonth, day: dayDay),
            title: title,
            timePeriod: PlanTimePeriod(rawValue: timePeriodRawValue) ?? .unspecified,
            startTime: startTime,
            priority: PlanPriority(rawValue: priorityRawValue) ?? .medium,
            memo: memo,
            createdAt: createdAt
        )
    }
}
