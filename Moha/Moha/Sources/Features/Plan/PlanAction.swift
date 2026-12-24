import Foundation

enum PlanAction {
    case selectDate(CalendarDay)
    case selectToday
    case addPlanButtonTapped
    case addPlan(Plan)
    case plansChanged(on: CalendarDay)
    case saveFailureAlertDismissed
    case addPlanSheetDismissed
    case appBecameActive(now: Date, calendar: Calendar)
    case dayChanged(now: Date, calendar: Calendar)
}
