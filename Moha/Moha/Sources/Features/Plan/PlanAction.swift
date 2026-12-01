import Foundation

enum PlanAction {
    case selectDate(CalendarDay)
    case selectToday
    case appBecameActive(now: Date, calendar: Calendar)
    case dayChanged(now: Date, calendar: Calendar)
}
