import XCTest
@testable import Moha

@MainActor
final class AppStoreTests: XCTestCase {
    func testConcurrentLoadsShareOneInitialization() async throws {
        let factory = DataActorFactory()
        let store = AppStore { try await factory.make() }

        async let first: Void = store.load()
        async let second: Void = store.load()
        await first
        await second
        await store.load()

        guard case .ready = store.state else {
            return XCTFail("데이터 액터가 준비되어야 한다.")
        }
        let attempts = await factory.attempts
        XCTAssertEqual(attempts, 1)
    }

    func testInitializationFailureCanBeRetried() async throws {
        let factory = DataActorFactory(failsFirstAttempt: true)
        let store = AppStore { try await factory.make() }

        await store.load()
        guard case .failed = store.state else {
            return XCTFail("초기화 실패 상태여야 한다.")
        }

        await store.load()
        guard case .ready = store.state else {
            return XCTFail("재시도 후 데이터 액터가 준비되어야 한다.")
        }
        let attempts = await factory.attempts
        XCTAssertEqual(attempts, 2)
    }
}

private actor DataActorFactory {
    enum Failure: Error {
        case initializationFailed
    }

    private let failsFirstAttempt: Bool
    private(set) var attempts = 0

    init(failsFirstAttempt: Bool = false) {
        self.failsFirstAttempt = failsFirstAttempt
    }

    func make() async throws -> PlanDataActor {
        attempts += 1
        if failsFirstAttempt && attempts == 1 {
            throw Failure.initializationFailed
        }
        return try await PlanDataActor.make(isStoredInMemoryOnly: true)
    }
}
