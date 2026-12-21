import Foundation

struct BatteryReading: Equatable {
    let percent: Int
    let onPower: Bool
    /// macOS's estimate: minutes to full while charging, minutes left on battery. Nil while it's still working it out.
    var minutes: Int? = nil
}

extension BatteryReading {
    /// From macOS's power source descriptions; nil on a Mac without a built-in battery.
    init?(sources: [[String: Any]], providingType: String) {
        guard let battery = sources.first(where: { $0["Type"] as? String == "InternalBattery" }),
              let current = battery["Current Capacity"] as? Int,
              let max = battery["Max Capacity"] as? Int, max > 0
        else { return nil }
        let onPower = providingType == "AC Power"
        // -1 while macOS works it out; some Macs report 65535. Anything over 100 hours isn't a real estimate.
        let estimate = battery[onPower ? "Time to Full Charge" : "Time to Empty"] as? Int
        self.init(percent: Int((Double(current) / Double(max) * 100).rounded()), onPower: onPower,
                  minutes: estimate.flatMap { (1..<6000).contains($0) ? $0 : nil })
    }
}

enum BatteryAlert: Equatable {
    case charging(percent: Int, minutes: Int? = nil)
    case low(percent: Int, minutes: Int? = nil)

    /// "35m to full", "1h 10m left"; nil when macOS has no estimate yet.
    var timeText: String? {
        switch self {
        case .charging(_, let minutes?): "\(Self.duration(minutes)) to full"
        case .low(_, let minutes?): "\(Self.duration(minutes)) left"
        default: nil
        }
    }

    private static func duration(_ minutes: Int) -> String {
        let h = minutes / 60, m = minutes % 60
        return h == 0 ? "\(m)m" : m == 0 ? "\(h)h" : "\(h)h \(m)m"
    }

    /// Whether the menu bar switch for this kind of alert is on.
    func isAllowed(charging: Bool, low: Bool) -> Bool {
        switch self {
        case .charging: charging
        case .low: low
        }
    }
}

/// Decides when a battery reading should flash a charging or low-battery alert in the notch.
struct BatteryAlertPolicy {
    /// Battery levels that each warn once per discharge.
    static let lowLevels = [20, 10]
    /// How long after an unplug the cable counts as loose: a reconnect stays quiet, and so does the low check.
    /// Call `update` again once this has passed, so a real unplug at low battery still warns.
    static let replugQuietPeriod: TimeInterval = 5

    private var wasOnPower: Bool?
    private var lastUnplugged: Date?
    private var warnedLevels: Set<Int> = []

    mutating func update(_ reading: BatteryReading, now: Date) -> BatteryAlert? {
        defer { wasOnPower = reading.onPower }
        let cableJustLoose = lastUnplugged.map { now.timeIntervalSince($0) < Self.replugQuietPeriod } ?? false

        if reading.onPower {
            warnedLevels = []
            // No alert on the first reading: the app launching while plugged in isn't a plug-in.
            guard wasOnPower == false, !cableJustLoose else { return nil }
            return .charging(percent: reading.percent, minutes: reading.minutes)
        }

        if wasOnPower == true { lastUnplugged = now; return nil }
        guard !cableJustLoose else { return nil }

        let crossed = Self.lowLevels.filter { reading.percent <= $0 && !warnedLevels.contains($0) }
        guard !crossed.isEmpty else { return nil }
        warnedLevels.formUnion(crossed)
        return .low(percent: reading.percent, minutes: reading.minutes)
    }
}
