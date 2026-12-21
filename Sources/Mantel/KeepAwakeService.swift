import AppKit
import IOKit.pwr_mgt

/// How long Keep Awake stays on.
enum KeepAwakeDuration: CaseIterable {
    case oneHour, twoHours, untilOff

    var title: String {
        switch self {
        case .oneHour: "1 hour"
        case .twoHours: "2 hours"
        case .untilOff: "Until turned off"
        }
    }

    var seconds: TimeInterval? {
        switch self {
        case .oneHour: 3600
        case .twoHours: 7200
        case .untilOff: nil
        }
    }
}

/// Stops the Mac and its screen going to sleep, as `caffeinate -d` does. The hold belongs to Mantel's
/// process, so macOS drops it if Mantel quits or crashes. Never saved: each launch starts with it off.
@MainActor
final class KeepAwakeService: ObservableObject {
    @Published private(set) var isOn = false
    /// When it turns itself off; nil for "Until turned off".
    @Published private(set) var until: Date?

    private let now: () -> Date
    private let hold: () -> IOPMAssertionID?
    private let release: (IOPMAssertionID) -> Void
    private var assertion: IOPMAssertionID?
    private var timer: Timer?
    private var wakeObserver: NSObjectProtocol?

    /// `hold` and `release` are swappable so tests don't keep the real Mac awake.
    init(now: @escaping () -> Date = Date.init, hold: @escaping () -> IOPMAssertionID? = KeepAwakeService.holdAwake,
         release: @escaping (IOPMAssertionID) -> Void = { IOPMAssertionRelease($0) }) {
        self.now = now
        self.hold = hold
        self.release = release
        // Timers don't count while the Mac sleeps: on wake, check the clock instead.
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.checkExpiry() }
        }
    }

    func turnOn(_ duration: KeepAwakeDuration) {
        turnOff()
        guard let id = hold() else { return }
        assertion = id
        isOn = true
        until = duration.seconds.map { now().addingTimeInterval($0) }
        if let until {
            let timer = Timer(fire: until, interval: 0, repeats: false) { [weak self] _ in
                // Firing is the end: don't re-check a clock that may have been set back.
                MainActor.assumeIsolated { self?.turnOff() }
            }
            RunLoop.main.add(timer, forMode: .common)
            self.timer = timer
        }
    }

    func turnOff() {
        timer?.invalidate()
        timer = nil
        if let assertion { release(assertion) }
        assertion = nil
        isOn = false
        until = nil
    }

    func checkExpiry() {
        guard let until, now() >= until else { return }
        turnOff()
    }

    nonisolated private static func holdAwake() -> IOPMAssertionID? {
        var id = IOPMAssertionID(0)
        let result = IOPMAssertionCreateWithName(kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString,
                                                 IOPMAssertionLevel(kIOPMAssertionLevelOn), "Mantel Keep Awake" as CFString, &id)
        return result == kIOReturnSuccess ? id : nil
    }
}
