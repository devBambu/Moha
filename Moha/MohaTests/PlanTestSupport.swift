import SwiftData
@testable import Moha

@MainActor
enum PlanTestSupport {
    static func makeContext() throws -> ModelContext {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: PlanPayload.self, configurations: configuration)
        return ModelContext(container)
    }
}
