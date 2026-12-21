import Foundation

nonisolated struct PlanDraft: Equatable, Sendable {
    let title: String
    let timePeriod: PlanTimePeriod
    let startTime: PlanTime?
    let priority: PlanPriority
    let memo: String?
}
