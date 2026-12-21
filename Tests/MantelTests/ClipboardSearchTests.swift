import AppKit
import SwiftUI
import Testing
@testable import Mantel

/// The clipboard search field in a real window, since focus and disappearing only happen there.
@MainActor
private final class SearchBox: ObservableObject {
    @Published var shown = true
    @Published var selection: Int?
    var typing = false
    var query = ""
    init(selection: Int?) { self.selection = selection }
}

private struct SearchHost: View {
    @ObservedObject var box: SearchBox
    var body: some View {
        if box.shown {
            ClipboardListView(items: [ClipboardItem(text: "hello", copiedAt: Date())], enabled: true, onCopy: { _ in },
                              selection: box.selection,
                              query: Binding(get: { box.query }, set: { box.query = $0 }),
                              typing: Binding(get: { box.typing }, set: { box.typing = $0 }))
        }
    }
}

@MainActor
private func host(_ box: SearchBox) -> NSWindow {
    let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 400, height: 200), styleMask: .titled,
                          backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.contentView = NSHostingView(rootView: SearchHost(box: box))
    window.makeKeyAndOrderFront(nil)
    return window
}

private func settle() { RunLoop.current.run(until: Date().addingTimeInterval(0.3)) }

// The test runner can't become the active app, so its window never takes the keyboard and the
// field can't really focus. This starts with the flag already on, as a focused search would leave it.
@MainActor
@Test(.enabled(if: !NSScreen.screens.isEmpty))
func searchLetsGoOfTypingWhenItCloses() {
    let box = SearchBox(selection: 0)
    box.typing = true
    let window = host(box)
    defer { window.close() }
    settle()
    box.shown = false                   // Esc or a copy closes the panel
    settle()
    #expect(!box.typing)
}
