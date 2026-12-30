nonisolated struct PlanSection: Identifiable, Equatable {
    let timePeriod: PlanTimePeriod
    let plans: [Plan]

    var id: PlanTimePeriod { timePeriod }
}
