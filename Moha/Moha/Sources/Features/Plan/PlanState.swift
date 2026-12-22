import Foundation

struct PlanState {
    var today: CalendarDay
    var selectedDate: CalendarDay
    var windowAnchorDate: CalendarDay
    var addPlanTargetDate: CalendarDay?
    var selectedDatePlanCount = 0
    var isPlanCountLoadFailed = false
    var isSaveFailed = false
}
