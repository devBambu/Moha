import Foundation
import SwiftData

@ModelActor
actor PlanDataActor {
    // 컨텍스트와 실행기가 메인 액터 밖에서 생성되도록 초기화 경로를 명시한다.
    @concurrent
    static func make(isStoredInMemoryOnly: Bool = false) async throws -> PlanDataActor {
        let schema = Schema([PlanPayload.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: isStoredInMemoryOnly)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        return PlanDataActor(modelContainer: container)
    }

    func fetchPlanCount(on date: CalendarDay) throws -> Int {
        let year = date.year
        let month = date.month
        let day = date.day
        let descriptor = FetchDescriptor<PlanPayload>(predicate: #Predicate {
            $0.dayYear == year && $0.dayMonth == month && $0.dayDay == day
        })
        return try modelContext.fetchCount(descriptor)
    }

    func fetchPlans(on date: CalendarDay, offset: Int = 0, limit: Int = 20) throws -> [Plan] {
        let year = date.year
        let month = date.month
        let day = date.day
        var plans: [Plan] = []
        var remainingOffset = offset
        let specifiedPeriods = [PlanTimePeriod.morning.rawValue, PlanTimePeriod.afternoon.rawValue,
                                PlanTimePeriod.evening.rawValue]

        // 저장된 문자열 순서와 nil 정렬이 화면의 순서와 달라, 시간대와 시각 유무별로 나눠 조회한다.
        for period in PlanTimePeriod.allCases {
            let rawValue = period.rawValue
            let isUnspecified = period == .unspecified
            for hasTime in [true, false] {
                try Task.checkCancellation()
                let predicate: Predicate<PlanPayload>
                if hasTime {
                    predicate = #Predicate {
                        $0.dayYear == year && $0.dayMonth == month && $0.dayDay == day
                        && (isUnspecified ? !specifiedPeriods.contains($0.timePeriodRawValue)
                            : $0.timePeriodRawValue == rawValue)
                        && $0.startHour != nil && $0.startMinute != nil
                    }
                } else {
                    predicate = #Predicate {
                        $0.dayYear == year && $0.dayMonth == month && $0.dayDay == day
                        && (isUnspecified ? !specifiedPeriods.contains($0.timePeriodRawValue)
                            : $0.timePeriodRawValue == rawValue)
                        && ($0.startHour == nil || $0.startMinute == nil)
                    }
                }
                var pageDescriptor = FetchDescriptor<PlanPayload>(
                    predicate: predicate,
                    sortBy: hasTime
                        ? [SortDescriptor(\PlanPayload.startHour), SortDescriptor(\PlanPayload.startMinute),
                           SortDescriptor(\PlanPayload.createdAt), SortDescriptor(\PlanPayload.id)]
                        : [SortDescriptor(\PlanPayload.createdAt), SortDescriptor(\PlanPayload.id)]
                )
                let count = try modelContext.fetchCount(pageDescriptor)
                if remainingOffset >= count {
                    remainingOffset -= count
                    continue
                }
                pageDescriptor.fetchOffset = remainingOffset
                pageDescriptor.fetchLimit = limit - plans.count
                let payloads = try modelContext.fetch(pageDescriptor)
                try Task.checkCancellation()
                plans.append(contentsOf: payloads.map { $0.toPlan() })
                remainingOffset = 0
                if plans.count == limit {
                    return plans
                }
            }
        }
        return plans
    }

    func save(_ plan: Plan) throws {
        modelContext.insert(PlanPayload(plan: plan))
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            throw error
        }
    }
}
