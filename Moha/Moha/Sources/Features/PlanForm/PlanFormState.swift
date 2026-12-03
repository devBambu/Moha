import Foundation

nonisolated struct PlanFormState: Equatable, Sendable {
    var title = ""
    var subjectID: Subject.ID?
    var availableSubjects: [Subject] = []
    var timePeriod = PlanTimePeriod.unspecified
    var startTime: PlanStartTime?
    var priority = PlanPriority.medium
    var memo = ""

    var canSubmit: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}
