import Foundation

/// How the open notch is edged: the soft glow, a thin rim in the same colour, or the rim with a little glow.
enum EdgeStyle: String, CaseIterable {
    case glow, rim, rimSoftGlow

    var title: String {
        switch self {
        case .glow: "Glow"
        case .rim: "Rim"
        case .rimSoftGlow: "Rim + faint glow"
        }
    }

    /// How much of the usual glow shows: all of it, none, or about 0.15 where the glow alone settles at 0.35.
    var glowScale: Double {
        switch self {
        case .glow: 1
        case .rim: 0
        case .rimSoftGlow: 0.43
        }
    }

    var showsRim: Bool { self != .glow }
}

/// The Look settings. The default is the glow, so updating changes nothing.
@MainActor
final class AppearanceSettings: ObservableObject {
    private static let edgeKey = "edgeStyle"
    private let defaults: UserDefaults

    @Published var edge: EdgeStyle {
        didSet { defaults.set(edge.rawValue, forKey: Self.edgeKey) }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        edge = defaults.string(forKey: Self.edgeKey).flatMap(EdgeStyle.init(rawValue:)) ?? .glow
    }
}
