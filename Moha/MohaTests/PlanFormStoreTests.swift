import XCTest
@testable import Moha

@MainActor
final class PlanFormStoreTests: XCTestCase {
    func testInitialState() {
        let store = PlanFormStore()

        XCTAssertEqual(store.state.timePeriod, .unspecified)
        XCTAssertEqual(store.state.priority, .medium)
        XCTAssertNil(store.state.startTime)
        XCTAssertFalse(store.state.canSubmit)
        XCTAssertTrue(store.state.availableSubjects.isEmpty)
    }

    func testSelectingTimePeriodSetsDefaultStartTime() {
        let store = PlanFormStore()
        let expectedStartTimes: [(PlanTimePeriod, PlanStartTime)] = [
            (.morning, PlanStartTime(hour: 9, minute: 0)),
            (.afternoon, PlanStartTime(hour: 14, minute: 0)),
            (.evening, PlanStartTime(hour: 19, minute: 0))
        ]

        for (timePeriod, expectedStartTime) in expectedStartTimes {
            store.send(.timePeriodSelected(timePeriod))

            XCTAssertEqual(store.state.timePeriod, timePeriod)
            XCTAssertEqual(store.state.startTime, expectedStartTime)
        }
    }

    func testSelectingUnspecifiedTimePeriodClearsStartTime() {
        let store = PlanFormStore()
        store.send(.timePeriodSelected(.evening))

        store.send(.timePeriodSelected(.unspecified))

        XCTAssertNil(store.state.startTime)
    }

    func testStartTimeCanBeChangedAndCleared() {
        let store = PlanFormStore()
        let startTime = PlanStartTime(hour: 10, minute: 30)
        store.send(.startTimeChanged(startTime))

        XCTAssertEqual(store.state.startTime, startTime)

        store.send(.startTimeCleared)

        XCTAssertNil(store.state.startTime)
    }

    func testCanSubmitRequiresNonWhitespaceTitle() {
        let store = PlanFormStore()
        store.send(.titleChanged(" \n\t "))

        XCTAssertFalse(store.state.canSubmit)

        store.send(.titleChanged("  수학 공부  "))

        XCTAssertTrue(store.state.canSubmit)
    }

    func testOtherActionsUpdateTheirFields() {
        let store = PlanFormStore()
        let subject = Subject(name: "수학")

        store.send(.subjectSelected(subject.id))
        store.send(.prioritySelected(.high))
        store.send(.memoChanged("문제집 20쪽"))

        XCTAssertEqual(store.state.subjectID, subject.id)
        XCTAssertEqual(store.state.priority, .high)
        XCTAssertEqual(store.state.memo, "문제집 20쪽")
    }
}
