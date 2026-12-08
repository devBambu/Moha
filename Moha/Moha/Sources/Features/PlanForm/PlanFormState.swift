import Foundation

nonisolated struct PlanFormState: Equatable, Sendable {
    static let memoCharacterLimit = 200

    var title = ""
    var subjectID: Subject.ID?
    var availableSubjects: [Subject] = []
    var timePeriod = PlanTimePeriod.unspecified
    var startTime: PlanTime?
    var priority = PlanPriority.medium
    var memo = ""

    var canSubmit: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}
