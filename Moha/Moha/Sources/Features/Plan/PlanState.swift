import Foundation

struct PlanState {
    var today: CalendarDay
    var selectedDate: CalendarDay
    var windowAnchorDate: CalendarDay
    var addPlanTargetDate: CalendarDay?
    var selectedDatePlans: [Plan] = []
    var isPlansLoading = true
    var isPlansLoadFailed = false
    var isSaveFailed = false
    var isSavingPlan = false
}
