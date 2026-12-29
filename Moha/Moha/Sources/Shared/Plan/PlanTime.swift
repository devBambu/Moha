import Foundation

nonisolated struct PlanTime: Hashable, Sendable, Comparable {
    let hour: Int
    let minute: Int

    static func < (lhs: PlanTime, rhs: PlanTime) -> Bool {
        if lhs.hour != rhs.hour {
            return lhs.hour < rhs.hour
        }
        return lhs.minute < rhs.minute
    }
}
