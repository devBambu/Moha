import Combine
import Foundation
import Observation

@MainActor
@Observable
final class PlanStore {
    private static let plansDidChange = Notification.Name("Moha.plansDidChange")
    private static let changedDateKey = "planDate"

    private(set) var state: PlanState

    private let dataActor: PlanDataActor
    private var calendar: Calendar
    @ObservationIgnored private var planChangeSubscription: AnyCancellable?
    @ObservationIgnored private(set) var plansLoadTask: Task<Void, Never>?

    @ObservationIgnored private(set) var planSaveTask: Task<Void, Never>?

    var visibleDates: [CalendarDay] {
        DateWindow.weekDates(around: state.windowAnchorDate, calendar: calendar)
    }

    var isSelectedDateToday: Bool {
        isToday(state.selectedDate)
    }

    var completedPlanCount: Int {
        0
    }

    var totalPlanCount: Int {
        state.selectedDateTotalPlanCount
    }

    var canLoadMorePlans: Bool {
        state.selectedDatePlans.count < state.selectedDateTotalPlanCount
    }

    var planSections: [PlanSection] {
        PlanTimePeriod.allCases.compactMap { period in
            let plans = state.selectedDatePlans.filter { $0.timePeriod == period }
            return plans.isEmpty ? nil : PlanSection(timePeriod: period, plans: plans)
        }
    }

    init(dataActor: PlanDataActor, now: Date = .now, calendar: Calendar = .current) {
        self.dataActor = dataActor
        self.calendar = calendar
        let today = CalendarDay(now, calendar: calendar)
        state = PlanState(
            today: today,
            selectedDate: today,
            windowAnchorDate: today,
            addPlanTargetDate: nil
        )
    }

    func send(_ action: PlanAction) {
        switch action {
        case .viewAppeared:
            guard planChangeSubscription == nil else { return }
            planChangeSubscription = NotificationCenter.default
                .publisher(for: Self.plansDidChange)
                // 저장 완료 알림은 MainActor의 Store에서 게시하므로 즉시 다음 조회 작업을 등록한다.
                .sink { [weak self] notification in
                    guard let self,
                          notification.object as? PlanDataActor === self.dataActor,
                          let date = notification.userInfo?[Self.changedDateKey] as? CalendarDay else { return }
                    self.send(.plansUpdated(on: date))
                }
            if plansLoadTask == nil {
                refreshPlans()
            }
        case .loadMorePlans:
            guard !state.isPlansLoading, !state.isLoadingMorePlans, canLoadMorePlans else { return }
            state.isLoadingMorePlans = true
            state.isMorePlansLoadFailed = false
            loadPlans(isInitialLoad: false)
        case let .selectDate(date):
            select(date)
        case .selectToday:
            select(state.today)
        case .addPlanButtonTapped:
            state.isSaveFailed = false
            state.addPlanTargetDate = state.selectedDate
        case let .addPlan(plan):
            addPlan(plan)
        case let .plansUpdated(date):
            if state.selectedDate == date {
                refreshPlans()
            }
        case .saveFailureAlertDismissed:
            state.isSaveFailed = false
        case .addPlanSheetDismissed:
            state.addPlanTargetDate = nil
            state.isSaveFailed = false
        case let .appBecameActive(now, calendar),
             let .dayChanged(now, calendar):
            // selectedDate·windowAnchorDate는 시간대와 무관한 날짜라 그대로 두고, 오늘만 새 시간대 기준으로 다시 계산
            refreshToday(now: now, calendar: calendar)
        }
    }
}

// Action
extension PlanStore {
    private func addPlan(_ plan: Plan) {
        guard let targetDate = state.addPlanTargetDate, !state.isSavingPlan else {
            return
        }

        var plan = plan
        plan.planDate = targetDate
        state.isSavingPlan = true
        state.isSaveFailed = false

        planSaveTask = Task { [weak self] in
            guard let self else { return }
            do {
                try await dataActor.save(plan)
                state.isSavingPlan = false
                state.isSaveFailed = false
                state.addPlanTargetDate = nil
                NotificationCenter.default.post(
                    name: Self.plansDidChange,
                    object: dataActor,
                    userInfo: [Self.changedDateKey: plan.planDate]
                )
            } catch {
                state.isSavingPlan = false
                state.isSaveFailed = true
            }
        }
    }

    private func select(_ date: CalendarDay) {
        state.selectedDate = date
        refreshPlans()

        guard !visibleDates.contains(date) else {
            return
        }

        state.windowAnchorDate = date
    }
    
    private func refreshPlans() {
        plansLoadTask?.cancel()
        state.selectedDatePlans = []
        state.selectedDateTotalPlanCount = 0
        state.isLoadingMorePlans = false
        state.isMorePlansLoadFailed = false
        state.isPlansLoading = true
        state.isPlansLoadFailed = false
        loadPlans(isInitialLoad: true)
    }

    private func loadPlans(isInitialLoad: Bool) {
        let date = state.selectedDate
        let offset = state.selectedDatePlans.count

        // 최초 조회를 포함해 최대 3번 시도하며, 대기 중 날짜가 바뀌면 이전 작업을 취소한다.
        plansLoadTask = Task { [weak self] in
            for attempt in 1...3 {
                if attempt > 1 {
                    do {
                        try await Task.sleep(for: .milliseconds(250))
                    } catch {
                        return
                    }
                }

                guard !Task.isCancelled, let self else { return }
                do {
                    let page = try await self.dataActor.fetchPlans(on: date, offset: offset)
                    guard !Task.isCancelled else { return }
                    if !isInitialLoad && page.totalCount != self.state.selectedDateTotalPlanCount {
                        self.refreshPlans()
                        return
                    }
                    self.state.selectedDatePlans.append(contentsOf: page.plans)
                    self.state.selectedDateTotalPlanCount = page.totalCount
                    self.state.isPlansLoading = false
                    self.state.isLoadingMorePlans = false
                    return
                } catch {
                    guard !Task.isCancelled else { return }
                    if attempt == 3 {
                        if isInitialLoad {
                            self.state.isPlansLoadFailed = true
                            self.state.isPlansLoading = false
                        } else {
                            self.state.isMorePlansLoadFailed = true
                            self.state.isLoadingMorePlans = false
                        }
                    }
                }
            }
        }
    }

    private func refreshToday(now: Date, calendar: Calendar) {
        self.calendar = calendar
        state.today = CalendarDay(now, calendar: calendar)
    }
}

// Logic
extension PlanStore {
    func isSelected(_ day: CalendarDay) -> Bool {
        day == state.selectedDate
    }
    
    func isToday(_ day: CalendarDay) -> Bool {
        day == state.today
    }
}
