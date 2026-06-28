import AppKit
import Foundation

final class GlobalShortcutMonitor {
    private var globalMonitor: Any?
    private var localMonitor: Any?
    private let handler: () -> Void
    private var lastFnTapAt: Date?
    private var fnWasPressed = false
    private let doubleTapInterval: TimeInterval = 0.45

    init(handler: @escaping () -> Void) {
        self.handler = handler
    }

    deinit {
        if let globalMonitor {
            NSEvent.removeMonitor(globalMonitor)
        }
        if let localMonitor {
            NSEvent.removeMonitor(localMonitor)
        }
    }

    func register() throws {
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            self?.handleFlagsChanged(event)
        }

        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            self?.handleFlagsChanged(event)
            return event
        }

        guard globalMonitor != nil || localMonitor != nil else {
            throw TypistError.shortcutRegistrationFailed
        }
    }

    private func handleFlagsChanged(_ event: NSEvent) {
        let fnIsPressed = event.modifierFlags.contains(.function)
        guard fnIsPressed != fnWasPressed else { return }
        fnWasPressed = fnIsPressed

        guard fnIsPressed else { return }
        let now = Date()
        defer { lastFnTapAt = now }

        guard let lastFnTapAt, now.timeIntervalSince(lastFnTapAt) <= doubleTapInterval else {
            return
        }

        self.lastFnTapAt = nil
        DispatchQueue.main.async { self.handler() }
    }
}
