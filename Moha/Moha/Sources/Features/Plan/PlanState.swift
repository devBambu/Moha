import Foundation

struct PlanState {
    var today: CalendarDay
    var selectedDate: CalendarDay
    var windowAnchorDate: CalendarDay
    var addPlanTargetDate: CalendarDay?
    var selectedDatePlans: [Plan] = []
    var selectedDateTotalPlanCount = 0
    var isPlansLoading = true
    var isPlansLoadFailed = false
    var isLoadingMorePlans = false
    var isMorePlansLoadFailed = false
    var isSaveFailed = false
    var isSavingPlan = false
}
