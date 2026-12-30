import Observation

@MainActor
@Observable
final class AppStore {
    enum State {
        case loading
        case ready(PlanDataActor)
        case failed
    }

    private(set) var state: State = .loading
    @ObservationIgnored private var initializationTask: Task<Void, Never>?
    private let makeDataActor: @Sendable () async throws -> PlanDataActor

    init(makeDataActor: @escaping @Sendable () async throws -> PlanDataActor = {
        try await PlanDataActor.make()
    }) {
        self.makeDataActor = makeDataActor
    }

    func load() async {
        if case .ready = state { return }
        if let initializationTask {
            await initializationTask.value
            return
        }

        state = .loading
        let task = Task {
            do {
                let dataActor = try await makeDataActor()
                state = .ready(dataActor)
            } catch {
                state = .failed
            }
        }
        initializationTask = task
        await task.value
        initializationTask = nil
    }
}
