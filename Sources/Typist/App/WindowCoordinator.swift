import AppKit
import SwiftUI

@MainActor
final class WindowCoordinator: NSObject, NSWindowDelegate {
    static let shared = WindowCoordinator()

    private var recorderWindow: NSWindow?
    private var snippetWindow: NSWindow?
    private var historyWindow: NSWindow?
    private var settingsWindow: NSWindow?
    private var snippetCloseTask: Task<Void, Never>?

    private override init() {
        super.init()
    }

    func showRecorder(controller: TypistController) {
        let view = RecorderView(controller: controller)
        recorderWindow = showFloating(window: recorderWindow, title: "Typist", size: NSSize(width: 190, height: 46), verticalOffset: 28, view: view)
    }

    func closeRecorder() {
        recorderWindow?.close()
        recorderWindow = nil
    }

    func openAccessibilitySettings() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") else {
            return
        }
        NSWorkspace.shared.open(url)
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
        snippetWindow = showFloating(window: nil, title: "Snippet", size: NSSize(width: 360, height: 140), verticalOffset: 18, view: view)
        snippetCloseTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 8_000_000_000)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                self?.closeSnippet()
            }
        }
    }

    func toggleHistory(controller: TypistController) {
        if let historyWindow, historyWindow.isVisible {
            closeHistory()
        } else {
            showHistory(controller: controller)
        }
    }

    func showHistory(controller: TypistController) {
        if historyWindow == nil {
            let window = NSWindow(
                contentRect: NSRect(origin: .zero, size: NSSize(width: 1280, height: 800)),
                styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                backing: .buffered,
                defer: false
            )
            window.title = "Typist"
            window.titlebarAppearsTransparent = true
            window.titleVisibility = .hidden
            window.isReleasedWhenClosed = false
            window.contentView = NSHostingView(rootView: HistoryView(controller: controller))
            window.setContentSize(NSSize(width: 1280, height: 800))
            window.center()
            window.delegate = self
            historyWindow = window
        }
        NSApp.setActivationPolicy(.regular)
        NSApplication.shared.activate(ignoringOtherApps: true)
        historyWindow?.makeKeyAndOrderFront(nil)
    }

    func closeHistory() {
        historyWindow?.close()
    }

    func showSettings(controller: TypistController) {
        let view = SettingsView(controller: controller)
        settingsWindow = showDocument(window: settingsWindow, title: "Settings", size: NSSize(width: 420, height: 260), view: view)
    }

    func closeSettings() {
        settingsWindow?.close()
    }

    // MARK: - NSWindowDelegate

    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        if window === historyWindow {
            historyWindow = nil
            NSApp.setActivationPolicy(.accessory)
        } else if window === settingsWindow {
            settingsWindow = nil
        }
    }

    private func showFloating<Content: View>(window: NSWindow?, title: String, size: NSSize, verticalOffset: CGFloat, view: Content) -> NSWindow {
        let window = window ?? NSPanel(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        window.title = title
        window.level = .statusBar
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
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
        window.delegate = self
        NSApplication.shared.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        return window
    }
}
