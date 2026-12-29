import Foundation

nonisolated struct PlanFormState: Equatable, Sendable {
    static let titleCharacterLimit = 30
    static let memoCharacterLimit = 200

    var planTitle = ""
    var projectID: Project.ID?
    var availableProjects: [Project] = []
    var timePeriod = PlanTimePeriod.unspecified
    var startTime: PlanTime?
    var priority = PlanPriority.medium
    var memo = ""

    var canSubmit: Bool {
        !planTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}
