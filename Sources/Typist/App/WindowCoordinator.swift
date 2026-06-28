import AppKit
import SwiftUI

@MainActor
final class WindowCoordinator {
    static let shared = WindowCoordinator()

    private var recorderWindow: NSWindow?
    private var snippetWindow: NSWindow?
    private var historyWindow: NSWindow?
    private var settingsWindow: NSWindow?
    private var settingsStore: SettingsStore?
    private var historyStore: SnippetHistoryStore?
    private var snippetCloseTask: Task<Void, Never>?

    private init() {}

    func configure(settingsStore: SettingsStore, historyStore: SnippetHistoryStore) {
        self.settingsStore = settingsStore
        self.historyStore = historyStore
    }

    func showRecorder(controller: TypistController) {
        let view = RecorderView(controller: controller)
        recorderWindow = showFloating(window: recorderWindow, title: "Typist", size: NSSize(width: 58, height: 20), verticalOffset: 18, view: view)
    }

    func closeRecorder() {
        recorderWindow?.close()
        recorderWindow = nil
    }

    func closeSnippet() {
        snippetCloseTask?.cancel()
        snippetCloseTask = nil
        snippetWindow?.close()
        snippetWindow = nil
    }

    func showSnippet(controller: TypistController) {
        closeSnippet()
        let view = SnippetPopupView(controller: controller)
        snippetWindow = showFloating(window: nil, title: "Snippet", size: NSSize(width: 150, height: 34), verticalOffset: 18, view: view)
        snippetCloseTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 2_250_000_000)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                self?.closeSnippet()
            }
        }
    }

    func showHistory(controller: TypistController) {
        let view = HistoryView(controller: controller)
        historyWindow = showDocument(window: historyWindow, title: "History", size: NSSize(width: 560, height: 440), view: view)
    }

    func showSettings(controller: TypistController) {
        let view = SettingsView(controller: controller)
        settingsWindow = showDocument(window: settingsWindow, title: "Settings", size: NSSize(width: 420, height: 260), view: view)
    }

    private func showFloating<Content: View>(window: NSWindow?, title: String, size: NSSize, verticalOffset: CGFloat, view: Content) -> NSWindow {
        let window = window ?? NSPanel(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        window.title = title
        window.level = .floating
        window.backgroundColor = .clear
        window.isOpaque = false
        window.hasShadow = true
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: view)
        window.setContentSize(size)
        positionAtBottomCenter(window, size: size, verticalOffset: verticalOffset)
        window.orderFrontRegardless()
        return window
    }

    private func positionAtBottomCenter(_ window: NSWindow, size: NSSize, verticalOffset: CGFloat) {
        let screenFrame = NSScreen.main?.visibleFrame ?? .zero
        let x = screenFrame.midX - (size.width / 2)
        let y = screenFrame.minY + verticalOffset
        window.setFrameOrigin(NSPoint(x: x, y: y))
    }

    private func showDocument<Content: View>(window: NSWindow?, title: String, size: NSSize, view: Content) -> NSWindow {
        let window = window ?? NSWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = title
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: view)
        window.setContentSize(size)
        window.center()
        NSApplication.shared.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        return window
    }
}
