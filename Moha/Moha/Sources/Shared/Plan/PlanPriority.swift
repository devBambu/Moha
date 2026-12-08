import Foundation

nonisolated enum PlanPriority: String, CaseIterable, Sendable {
    case low
    case medium
    case high

    var title: String {
        switch self {
        case .low:
            String(localized: "PlanPriority.low")
        case .medium:
            String(localized: "PlanPriority.medium")
        case .high:
            String(localized: "PlanPriority.high")
        }
    }
}
