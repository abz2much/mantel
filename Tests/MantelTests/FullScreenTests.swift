import Testing
@testable import Mantel

/// Shaped like macOS's own report of each display's Spaces (type 4 is a full-screen Space).
private func display(_ id: String, type: Int) -> [String: Any] {
    ["Display Identifier": id, "Current Space": ["type": type, "id64": 5]]
}

@Test func fullScreenSpaceOnThisDisplay() {
    #expect(FullScreen.isFullScreen(display: "A", spaces: [display("A", type: 4)]))
}

@Test func ordinarySpaceIsNotFullScreen() {
    #expect(!FullScreen.isFullScreen(display: "A", spaces: [display("A", type: 0)]))
}

@Test func fullScreenOnAnotherDisplayDoesNotCount() {
    #expect(!FullScreen.isFullScreen(display: "A", spaces: [display("A", type: 0), display("B", type: 4)]))
}

/// With "Displays have separate Spaces" off, macOS reports one entry called "Main" for every display.
@Test func sharedSpacesApplyToEveryDisplay() {
    #expect(FullScreen.isFullScreen(display: "A", spaces: [display("Main", type: 4)]))
}

@Test func unreadableReportIsNotFullScreen() {
    #expect(!FullScreen.isFullScreen(display: "A", spaces: []))
    #expect(!FullScreen.isFullScreen(display: "A", spaces: [["Display Identifier": "A"]]))
    #expect(!FullScreen.isFullScreen(display: nil, spaces: [display("A", type: 4)]))
}

/// macOS returning nothing from the private call means "not full screen", not a crash.
@Test func noAnswerMeansNoSpaces() {
    #expect(FullScreen.spaces(from: nil).isEmpty)
}
