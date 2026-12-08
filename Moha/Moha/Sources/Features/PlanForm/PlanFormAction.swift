import Foundation

nonisolated enum PlanFormAction: Sendable {
    case titleChanged(String)
    case subjectSelected(Subject.ID?)
    case timePeriodSelected(PlanTimePeriod)
    case startTimeChanged(PlanTime)
    case startTimeCleared
    case prioritySelected(PlanPriority)
    case memoChanged(String)
}
