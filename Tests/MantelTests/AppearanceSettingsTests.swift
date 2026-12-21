import Foundation
import Testing
@testable import Mantel

private func freshDefaults() -> UserDefaults {
    let name = "appearance-\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return defaults
}

@MainActor
@Test func edgeDefaultsToGlow() {
    #expect(AppearanceSettings(defaults: freshDefaults()).edge == .glow)
}

@MainActor
@Test func edgePersists() {
    let defaults = freshDefaults()
    AppearanceSettings(defaults: defaults).edge = .rim
    #expect(AppearanceSettings(defaults: defaults).edge == .rim)
}

@MainActor
@Test func unknownStoredValueFallsBackToGlow() {
    let defaults = freshDefaults()
    defaults.set("sparkles", forKey: "edgeStyle")
    #expect(AppearanceSettings(defaults: defaults).edge == .glow)
}

@Test func glowScales() {
    #expect(EdgeStyle.allCases.map(\.glowScale) == [1, 0, 0.43])
    #expect(EdgeStyle.allCases.map(\.showsRim) == [false, true, true])
    #expect(EdgeStyle.allCases.map(\.title) == ["Glow", "Rim", "Rim + faint glow"])
}
