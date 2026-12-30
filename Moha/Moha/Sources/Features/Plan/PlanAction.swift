import Foundation

enum PlanAction {
    case viewAppeared
    case loadMorePlans
    case selectDate(CalendarDay)
    case selectToday
    case addPlanButtonTapped
    case addPlan(Plan)
    case plansUpdated(on: CalendarDay)
    case saveFailureAlertDismissed
    case addPlanSheetDismissed
    case appBecameActive(now: Date, calendar: Calendar)
    case dayChanged(now: Date, calendar: Calendar)
}
