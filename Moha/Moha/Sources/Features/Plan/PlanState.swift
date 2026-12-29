import Foundation

struct PlanState {
    var today: CalendarDay
    var selectedDate: CalendarDay
    var windowAnchorDate: CalendarDay
    var addPlanTargetDate: CalendarDay?
    var selectedDatePlans: [Plan] = []
    var selectedDatePlanCount: Int { selectedDatePlans.count }
    var isPlanCountLoadFailed = false
    var isSaveFailed = false
}
