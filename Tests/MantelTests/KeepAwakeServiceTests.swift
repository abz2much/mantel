import Foundation
import IOKit.pwr_mgt
import Testing
@testable import Mantel

/// Records holds and releases instead of keeping the real Mac awake.
@MainActor
private final class FakePower {
    var now = Date(timeIntervalSince1970: 1_000_000)
    var held: [IOPMAssertionID] = []
    var released: [IOPMAssertionID] = []
    var fails = false
    private var next: IOPMAssertionID = 1

    func service() -> KeepAwakeService {
        KeepAwakeService(now: { self.now },
                         hold: { if self.fails { return nil }; defer { self.next += 1 }; self.held.append(self.next); return self.next },
                         release: { self.released.append($0) })
    }
}

@MainActor
@Test func turningOnHoldsOneAssertion() {
    let power = FakePower()
    let awake = power.service()
    awake.turnOn(.oneHour)
    #expect(power.held == [1])
    #expect(awake.isOn)
    #expect(awake.until == power.now.addingTimeInterval(3600))
}

@MainActor
@Test func turningOnAgainReplacesTheTime() {
    let power = FakePower()
    let awake = power.service()
    awake.turnOn(.oneHour)
    awake.turnOn(.untilOff)
    #expect(power.released == [1])
    #expect(power.held == [1, 2])
    #expect(awake.isOn)
    #expect(awake.until == nil)
}

@MainActor
@Test func turningOffReleases() {
    let power = FakePower()
    let awake = power.service()
    awake.turnOn(.twoHours)
    awake.turnOff()
    #expect(power.released == [1])
    #expect(!awake.isOn)
    #expect(awake.until == nil)
}

/// Timers don't count while the Mac sleeps, so the time is checked against the clock on wake.
@MainActor
@Test func expiredWhileAsleepTurnsOffOnCheck() {
    let power = FakePower()
    let awake = power.service()
    awake.turnOn(.oneHour)
    power.now = power.now.addingTimeInterval(30 * 60)
    awake.checkExpiry()
    #expect(awake.isOn)
    power.now = power.now.addingTimeInterval(2 * 3600)
    awake.checkExpiry()
    #expect(!awake.isOn)
    #expect(power.released == [1])
}

@MainActor
@Test func failedHoldStaysOff() {
    let power = FakePower()
    power.fails = true
    let awake = power.service()
    awake.turnOn(.oneHour)
    #expect(!awake.isOn)
}

@Test func durations() {
    #expect(KeepAwakeDuration.allCases.map(\.title) == ["1 hour", "2 hours", "Until turned off"])
    #expect(KeepAwakeDuration.allCases.map(\.seconds) == [3600, 7200, nil])
}

/// The timer firing is the end, even if the clock now reads a little earlier (it was set back).
@MainActor
@Test func timerFiringTurnsOffEvenIfTheClockIsBehind() {
    let power = FakePower()
    let awake = power.service()
    awake.turnOn(.oneHour)              // ends at fake now + 1 h, long past in real time, so the timer fires at once
    RunLoop.current.run(until: Date().addingTimeInterval(0.1))
    #expect(!awake.isOn)                // the fake clock still reads before the end
    #expect(power.released == [1])
}
