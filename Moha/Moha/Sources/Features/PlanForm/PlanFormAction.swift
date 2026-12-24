import Foundation

nonisolated enum PlanFormAction: Sendable {
    case planTitleChanged(String)
    case projectSelected(Project.ID?)
    case timePeriodSelected(PlanTimePeriod)
    case startTimeChanged(PlanTime)
    case startTimeCleared
    case prioritySelected(PlanPriority)
    case memoChanged(String)
}
