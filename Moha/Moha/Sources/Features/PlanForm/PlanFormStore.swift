import Foundation
import Observation

@MainActor
@Observable
final class PlanFormStore {
    private(set) var state = PlanFormState()

    func makePlan(planDate: CalendarDay) -> Plan? {
        guard state.canSubmit else {
            return nil
        }

        let memo = state.memo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? nil
            : state.memo

        return Plan(
            planDate: planDate,
            title: state.planTitle.trimmingCharacters(in: .whitespacesAndNewlines),
            timePeriod: state.timePeriod,
            startTime: state.startTime,
            priority: state.priority,
            memo: memo
        )
    }

    func send(_ action: PlanFormAction) {
        switch action {
        case let .planTitleChanged(planTitle):
            state.planTitle = String(planTitle.prefix(PlanFormState.titleCharacterLimit))
        case let .projectSelected(projectID):
            state.projectID = projectID
        case let .timePeriodSelected(timePeriod):
            state.timePeriod = timePeriod
            state.startTime = timePeriod.defaultStartTime
        case let .startTimeChanged(startTime):
            state.startTime = startTime
            state.timePeriod = PlanTimePeriod(startTime: startTime)
        case .startTimeCleared:
            state.startTime = nil
        case let .prioritySelected(priority):
            state.priority = priority
        case let .memoChanged(memo):
            state.memo = String(memo.prefix(PlanFormState.memoCharacterLimit))
        }
    }
}
