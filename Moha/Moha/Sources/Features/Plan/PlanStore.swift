import Combine
import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class PlanStore {
    private static let plansDidChange = Notification.Name("Moha.plansDidChange")
    private static let changedDateKey = "planDate"

    private(set) var state: PlanState

    private let modelContext: ModelContext
    private var calendar: Calendar
    @ObservationIgnored private var planChangeSubscription: AnyCancellable?
    @ObservationIgnored private(set) var plansLoadTask: Task<Void, Never>?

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
        state.selectedDatePlans.count
    }

    var planSections: [PlanSection] {
        PlanTimePeriod.allCases.compactMap { period in
            let plans = state.selectedDatePlans.filter { $0.timePeriod == period }.sorted { lhs, rhs in
                if lhs.startTime != rhs.startTime {
                    if let lhsTime = lhs.startTime, let rhsTime = rhs.startTime {
                        return lhsTime < rhsTime
                    }
                    return lhs.startTime != nil
                }
                if lhs.createdAt != rhs.createdAt {
                    return lhs.createdAt < rhs.createdAt
                }
                return lhs.id.uuidString < rhs.id.uuidString
            }
            return plans.isEmpty ? nil : PlanSection(timePeriod: period, plans: plans)
        }
    }

    init(modelContext: ModelContext, now: Date = .now, calendar: Calendar = .current) {
        self.modelContext = modelContext
        self.calendar = calendar
        let today = CalendarDay(now, calendar: calendar)
        state = PlanState(
            today: today,
            selectedDate: today,
            windowAnchorDate: today,
            addPlanTargetDate: nil
        )
        refreshPlans()
        planChangeSubscription = NotificationCenter.default
            .publisher(for: Self.plansDidChange, object: modelContext.container)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] notification in
                guard let date = notification.userInfo?[Self.changedDateKey] as? CalendarDay else { return }
                self?.send(.plansUpdated(on: date))
            }
    }

    func send(_ action: PlanAction) {
        switch action {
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
        guard let targetDate = state.addPlanTargetDate else {
            return
        }

        var plan = plan
        plan.planDate = targetDate
        modelContext.insert(PlanPayload(plan: plan))

        do {
            try modelContext.save()
            state.isSaveFailed = false
            state.addPlanTargetDate = nil
            NotificationCenter.default.post(
                name: Self.plansDidChange,
                object: modelContext.container,
                userInfo: [Self.changedDateKey: plan.planDate]
            )
        } catch {
            modelContext.rollback()
            state.isSaveFailed = true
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
        state.isPlansLoading = true
        state.isPlansLoadFailed = false
        let year = state.selectedDate.year
        let month = state.selectedDate.month
        let day = state.selectedDate.day
        let descriptor = FetchDescriptor<PlanPayload>(predicate: #Predicate {
            $0.dayYear == year && $0.dayMonth == month && $0.dayDay == day
        })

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
                    self.state.selectedDatePlans = try self.modelContext.fetch(descriptor).map { $0.toPlan() }
                    self.state.isPlansLoading = false
                    return
                } catch {
                    if attempt == 3 {
                        self.state.selectedDatePlans = []
                        self.state.isPlansLoadFailed = true
                        self.state.isPlansLoading = false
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
