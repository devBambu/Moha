import Foundation

nonisolated struct Plan: Identifiable, Equatable, Sendable {
    var id: UUID = UUID()
    var planDate: CalendarDay
    var title: String
    var timePeriod: PlanTimePeriod = .unspecified
    var startTime: PlanTime?
    var priority: PlanPriority = .medium
    var memo: String?
    var createdAt: Date = .now
}
