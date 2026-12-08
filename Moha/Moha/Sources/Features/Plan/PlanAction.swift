import Foundation

enum PlanAction {
    case selectDate(CalendarDay)
    case selectToday
    case addPlanButtonTapped
    case addPlanSheetDismissed
    case appBecameActive(now: Date, calendar: Calendar)
    case dayChanged(now: Date, calendar: Calendar)
}
