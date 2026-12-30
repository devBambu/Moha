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

    func fetchPlans(on date: CalendarDay) throws -> [Plan] {
        let year = date.year
        let month = date.month
        let day = date.day
        let descriptor = FetchDescriptor<PlanPayload>(predicate: #Predicate {
            $0.dayYear == year && $0.dayMonth == month && $0.dayDay == day
        })
        return try modelContext.fetch(descriptor).map { $0.toPlan() }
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
