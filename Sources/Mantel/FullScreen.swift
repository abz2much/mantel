import AppKit

/// Whether a display is showing a full-screen Space (a video, or an app's green-button full screen).
///
/// Window sizes can't tell: on a notch screen a full-screen window sits below the notch, exactly where a
/// maximised one does. macOS's own list of Spaces can, without any permission, but it's an undocumented
/// call. If a macOS update removes it, `spaces()` returns nothing and Mantel simply stops hiding.
enum FullScreen {
    /// The Space type macOS uses for full screen.
    private static let fullScreenType = 4

    /// `display` is the display's UUID; with "Displays have separate Spaces" off, macOS reports one "Main" entry for all.
    static func isFullScreen(display: String?, spaces: [[String: Any]]) -> Bool {
        guard let display else { return false }
        return spaces.contains { entry in
            let id = entry["Display Identifier"] as? String
            let current = entry["Current Space"] as? [String: Any]
            return (id == display || id == "Main") && current?["type"] as? Int == fullScreenType
        }
    }

    /// Each display's current Space, as macOS reports it; empty if the call isn't there.
    static func spaces() -> [[String: Any]] {
        guard let connection, let copySpaces else { return [] }
        return spaces(from: copySpaces(connection()))
    }

    /// The call's answer as a list; nothing back counts as no Spaces.
    static func spaces(from copied: Unmanaged<CFArray>?) -> [[String: Any]] {
        copied?.takeRetainedValue() as? [[String: Any]] ?? []
    }

    /// The identifier `spaces()` uses for a display.
    static func uuid(ofDisplay id: Int) -> String? {
        guard let uuid = CGDisplayCreateUUIDFromDisplayID(CGDirectDisplayID(id))?.takeRetainedValue() else { return nil }
        return CFUUIDCreateString(nil, uuid) as String?
    }

    private typealias ConnectionFn = @convention(c) () -> Int32
    private typealias CopySpacesFn = @convention(c) (Int32) -> Unmanaged<CFArray>?
    private static let handle = dlopen(nil, RTLD_NOW)
    private static let connection = dlsym(handle, "CGSMainConnectionID").map { unsafeBitCast($0, to: ConnectionFn.self) }
    private static let copySpaces = dlsym(handle, "CGSCopyManagedDisplaySpaces").map { unsafeBitCast($0, to: CopySpacesFn.self) }
}
