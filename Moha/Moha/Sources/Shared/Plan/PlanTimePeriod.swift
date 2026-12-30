import Foundation

nonisolated enum PlanTimePeriod: String, CaseIterable, Sendable {
    case morning
    case afternoon
    case evening
    case unspecified

    init(startTime: PlanTime) {
        switch startTime.hour {
        case ..<12:
            self = .morning
        case ..<18:
            self = .afternoon
        default:
            self = .evening
        }
    }

    var defaultStartTime: PlanTime? {
        switch self {
        case .morning:
            PlanTime(hour: 9, minute: 0)
        case .afternoon:
            PlanTime(hour: 14, minute: 0)
        case .evening:
            PlanTime(hour: 19, minute: 0)
        case .unspecified:
            nil
        }
    }
    
    var title: String {
        switch self {
        case .morning:
            String(localized: "PlanTimePeriod.morning")
        case .afternoon:
            String(localized: "PlanTimePeriod.afternoon")
        case .evening:
            String(localized: "PlanTimePeriod.evening")
        case .unspecified:
            String(localized: "PlanTimePeriod.unspecified")
        }
    }
}
