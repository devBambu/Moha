import Foundation

nonisolated enum PlanTimePeriod: String, CaseIterable, Sendable {
    case morning
    case afternoon
    case evening
    case unspecified

    var defaultStartTime: PlanStartTime? {
        switch self {
        case .morning:
            PlanStartTime(hour: 9, minute: 0)
        case .afternoon:
            PlanStartTime(hour: 14, minute: 0)
        case .evening:
            PlanStartTime(hour: 19, minute: 0)
        case .unspecified:
            nil
        }
    }
}
