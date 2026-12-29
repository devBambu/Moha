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
        XCTAssertTrue(store.state.availableProjects.isEmpty)
    }

    func testSelectingTimePeriodSetsDefaultStartTime() {
        let store = PlanFormStore()
        let expectedStartTimes: [(PlanTimePeriod, PlanTime)] = [
            (.morning, PlanTime(hour: 9, minute: 0)),
            (.afternoon, PlanTime(hour: 14, minute: 0)),
            (.evening, PlanTime(hour: 19, minute: 0))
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

        XCTAssertEqual(store.state.timePeriod, .unspecified)
        XCTAssertNil(store.state.startTime)
    }

    func testStartTimeCanBeChangedAndCleared() {
        let store = PlanFormStore()
        let startTime = PlanTime(hour: 10, minute: 30)
        store.send(.startTimeChanged(startTime))

        XCTAssertEqual(store.state.startTime, startTime)

        store.send(.startTimeCleared)

        XCTAssertNil(store.state.startTime)
        XCTAssertEqual(store.state.timePeriod, .morning)
    }

    func testConfirmingStartTimeSelectsMatchingTimePeriodAndKeepsExactTime() {
        let store = PlanFormStore()
        let cases: [(PlanTime, PlanTimePeriod)] = [
            (PlanTime(hour: 0, minute: 0), .morning),
            (PlanTime(hour: 11, minute: 59), .morning),
            (PlanTime(hour: 12, minute: 0), .afternoon),
            (PlanTime(hour: 17, minute: 59), .afternoon),
            (PlanTime(hour: 18, minute: 0), .evening),
            (PlanTime(hour: 23, minute: 59), .evening)
        ]

        for (startTime, expectedPeriod) in cases {
            store.send(.startTimeChanged(startTime))

            XCTAssertEqual(store.state.timePeriod, expectedPeriod, "\(startTime)")
            XCTAssertEqual(store.state.startTime, startTime)
        }
    }

    func testTitleIsLimitedToThirtyCharacters() {
        let store = PlanFormStore()
        let title = String(repeating: "한", count: 29) + "👨‍👩‍👧‍👦"

        store.send(.planTitleChanged(title))
        XCTAssertEqual(store.state.planTitle, title)

        store.send(.planTitleChanged(title + "글"))
        XCTAssertEqual(store.state.planTitle, title)
    }

    func testCanSubmitRequiresNonWhitespaceTitle() {
        let store = PlanFormStore()
        store.send(.planTitleChanged(" \n\t "))

        XCTAssertFalse(store.state.canSubmit)

        store.send(.planTitleChanged("  수학 공부  "))

        XCTAssertTrue(store.state.canSubmit)
    }

    func testOtherActionsUpdateTheirFields() {
        let store = PlanFormStore()
        let project = Project(name: "모하")

        store.send(.projectSelected(project.id))
        store.send(.prioritySelected(.high))
        store.send(.memoChanged("문제집 20쪽"))

        XCTAssertEqual(store.state.projectID, project.id)
        XCTAssertEqual(store.state.priority, .high)
        XCTAssertEqual(store.state.memo, "문제집 20쪽")
    }
}
