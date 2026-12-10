//
//  EngineActivityTests.swift
//  EngineTests
//

import XCTest
@testable import Engine

@MainActor
final class EngineActivityTests: XCTestCase {

    func testIdleByDefault() {
        let activity = EngineActivity()

        XCTAssertFalse(activity.isBusy)
        XCTAssertEqual(activity.epoch, 0)
    }

    func testBeginMarksBusyAndBumpsEpoch() {
        let activity = EngineActivity()

        _ = activity.begin()

        XCTAssertTrue(activity.isBusy)
        XCTAssertEqual(activity.epoch, 1)
    }

    func testEachBeginBumpsEpoch() {
        let activity = EngineActivity()

        _ = activity.begin()
        _ = activity.begin()

        XCTAssertEqual(activity.epoch, 2)
    }

    func testEndReleasesItsToken() {
        let activity = EngineActivity()
        let token = activity.begin()

        activity.end(token)

        XCTAssertFalse(activity.isBusy)
    }

    func testEndDoesNotChangeEpoch() {
        let activity = EngineActivity()
        let token = activity.begin()

        activity.end(token)

        XCTAssertEqual(activity.epoch, 1)
    }

    func testStaysBusyUntilEveryHolderEnds() {
        let activity = EngineActivity()
        let first = activity.begin()
        let second = activity.begin()

        activity.end(first)
        XCTAssertTrue(activity.isBusy)

        activity.end(second)
        XCTAssertFalse(activity.isBusy)
    }

    func testEndWithNilOrUnknownTokenIsIgnored() {
        let activity = EngineActivity()
        let token = activity.begin()

        activity.end(nil)
        activity.end(UUID())

        XCTAssertTrue(activity.isBusy)
        _ = token
    }

    func testListenerIsCalledOnBeginAndEnd() {
        let activity = EngineActivity()
        let calls = CallCounter()
        activity.addListener { calls.value += 1 }

        let token = activity.begin()
        activity.end(token)

        XCTAssertEqual(calls.value, 2)
    }

    func testEndingTheSameTokenTwiceNotifiesOnce() {
        let activity = EngineActivity()
        let calls = CallCounter()
        let token = activity.begin()
        activity.addListener { calls.value += 1 }

        activity.end(token)
        activity.end(token)

        XCTAssertEqual(calls.value, 1)
    }

    func testIgnoredEndDoesNotNotify() {
        let activity = EngineActivity()
        let calls = CallCounter()
        activity.addListener { calls.value += 1 }

        activity.end(nil)
        activity.end(UUID())

        XCTAssertEqual(calls.value, 0)
    }

    // MARK: - Приоритетная работа и одалживание

    func testPriorityWorkMakesEngineBusyForOrdinaryBackground() {
        let activity = EngineActivity()
        let token = activity.beginPriority()

        XCTAssertTrue(activity.isBusy)
        XCTAssertTrue(activity.isFreeForPriorityWork)
        XCTAssertEqual(activity.epoch, 1)

        activity.end(token)
        XCTAssertFalse(activity.isBusy)
    }

    func testScreenHoldsEngineUntilItLendsIt() {
        let activity = EngineActivity()
        let screen = activity.begin()
        XCTAssertFalse(activity.isFreeForPriorityWork)

        activity.lend(screen)
        XCTAssertTrue(activity.isFreeForPriorityWork)
        // подписки по-прежнему ждут
        XCTAssertTrue(activity.isBusy)
    }

    func testReclaimBumpsEpochAndTakesEngineBack() {
        let activity = EngineActivity()
        let screen = activity.begin()
        activity.lend(screen)
        let before = activity.epoch

        activity.reclaim(screen)

        XCTAssertEqual(activity.epoch, before + 1)
        XCTAssertFalse(activity.isFreeForPriorityWork)
    }

    func testReclaimWithoutLendIsIgnored() {
        let activity = EngineActivity()
        let screen = activity.begin()
        let before = activity.epoch

        activity.reclaim(screen)

        XCTAssertEqual(activity.epoch, before)
    }

    func testEndingLentTokenFreesEngine() {
        let activity = EngineActivity()
        let screen = activity.begin()
        activity.lend(screen)

        activity.end(screen)

        XCTAssertFalse(activity.isBusy)
        XCTAssertTrue(activity.isFreeForPriorityWork)
    }
}

/// Счётчик вызовов подписчика. Класс, а не `var`: замыкание с глобальным
/// актором в Swift 6 считается Sendable и не может менять захваченную переменную.
@MainActor
private final class CallCounter {
    var value = 0
}
