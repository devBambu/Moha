import Observation

@MainActor
@Observable
final class PlanFormStore {
    private(set) var state = PlanFormState()

    func send(_ action: PlanFormAction) {
        switch action {
        case let .planTitleChanged(planTitle):
            state.planTitle = planTitle
        case let .subjectSelected(subjectID):
            state.subjectID = subjectID
        case let .timePeriodSelected(timePeriod):
            state.timePeriod = timePeriod
            state.startTime = timePeriod.defaultStartTime
        case let .startTimeChanged(startTime):
            state.startTime = startTime
        case .startTimeCleared:
            state.startTime = nil
        case let .prioritySelected(priority):
            state.priority = priority
        case let .memoChanged(memo):
            state.memo = String(memo.prefix(PlanFormState.memoCharacterLimit))
        }
    }
}
