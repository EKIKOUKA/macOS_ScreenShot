import XCTest

/// "Restart macshot" (permission reset, settings import) launches the
/// replacement while the old instance still runs. The replacement must not
/// quit as a duplicate, but a real second launch still must.
nonisolated final class RelaunchHandoffTests: MainActorTestCase, @unchecked Sendable {
    @MainActor private var defaults: UserDefaults!
    @MainActor private var suiteName: String!

    @MainActor override func setUpOnMainActor() {
        super.setUpOnMainActor()
        suiteName = "RelaunchHandoffTests-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
    }

    @MainActor override func tearDownOnMainActor() {
        defaults.removePersistentDomain(forName: suiteName)
        super.tearDownOnMainActor()
    }

    @MainActor func testReplacementOfTheRecordingInstanceIsAllowedOnce() {
        let now = Date()
        RelaunchHandoff.record(pid: 4242, now: now, defaults: defaults)
        XCTAssertTrue(RelaunchHandoff.claim(otherPIDs: [4242], now: now.addingTimeInterval(2), defaults: defaults))
        // Consumed: a later duplicate launch is not excused.
        XCTAssertFalse(RelaunchHandoff.claim(otherPIDs: [4242], now: now.addingTimeInterval(3), defaults: defaults))
        XCTAssertNil(defaults.object(forKey: RelaunchHandoff.pidKey))
        XCTAssertNil(defaults.object(forKey: RelaunchHandoff.dateKey))
    }

    @MainActor func testOrdinaryDuplicateLaunchStillQuits() {
        XCTAssertFalse(RelaunchHandoff.claim(otherPIDs: [4242], defaults: defaults))
    }

    @MainActor func testHandoffFromAnotherInstanceDoesNotExcuseThisOne() {
        let now = Date()
        RelaunchHandoff.record(pid: 1111, now: now, defaults: defaults)
        XCTAssertFalse(RelaunchHandoff.claim(otherPIDs: [4242], now: now, defaults: defaults))
        RelaunchHandoff.record(pid: 1111, now: now, defaults: defaults)
        XCTAssertFalse(RelaunchHandoff.claim(otherPIDs: [1111, 4242], now: now, defaults: defaults))
    }

    @MainActor func testStaleOrFutureHandoffIsIgnored() {
        let now = Date()
        RelaunchHandoff.record(pid: 4242, now: now, defaults: defaults)
        XCTAssertFalse(RelaunchHandoff.claim(otherPIDs: [4242], now: now.addingTimeInterval(RelaunchHandoff.lifetime + 1), defaults: defaults))
        RelaunchHandoff.record(pid: 4242, now: now, defaults: defaults)
        XCTAssertFalse(RelaunchHandoff.claim(otherPIDs: [4242], now: now.addingTimeInterval(-5), defaults: defaults))
    }

    @MainActor func testLaunchWithNoOtherInstanceClearsALeftoverRecord() {
        RelaunchHandoff.record(pid: 4242, defaults: defaults)
        XCTAssertFalse(RelaunchHandoff.claim(otherPIDs: [], defaults: defaults))
        XCTAssertNil(defaults.object(forKey: RelaunchHandoff.pidKey))
    }

    @MainActor func testHandoffKeysAreNotExportedWithSettings() {
        XCTAssertTrue(SettingsPortability.excludedKeys.contains(RelaunchHandoff.pidKey))
        XCTAssertTrue(SettingsPortability.excludedKeys.contains(RelaunchHandoff.dateKey))
    }
}
