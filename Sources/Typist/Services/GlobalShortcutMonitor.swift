import AppKit
import ApplicationServices
import Foundation

final class GlobalShortcutMonitor {
    private var globalMonitor: Any?
    private var localMonitor: Any?
    private let handler: () -> Void
    private var lastFnTapAt: Date?
    private var fnWasPressed = false
    private var lastControlTapAt: Date?
    private var controlWasPressed = false
    private let doubleTapInterval: TimeInterval = 0.45

    private var lastTriggeredAt: Date?
    private let triggerThrottleInterval: TimeInterval = 0.35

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

    func register(promptForAccessibility: Bool = true) throws {
        let isTrusted = Self.accessibilityIsTrusted(prompt: promptForAccessibility)
        print("[DEBUG] GlobalShortcutMonitor: register - accessibility trusted = \(isTrusted)")

        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            print("[DEBUG] GlobalShortcutMonitor: received global flagsChanged event")
            self?.handleFlagsChanged(event)
        }

        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            print("[DEBUG] GlobalShortcutMonitor: received local flagsChanged event")
            self?.handleFlagsChanged(event)
            return event
        }

        guard globalMonitor != nil || localMonitor != nil else {
            print("[DEBUG] GlobalShortcutMonitor: failed to create event monitors")
            throw TypistError.shortcutRegistrationFailed
        }
    }

    static func accessibilityIsTrusted(prompt: Bool = false) -> Bool {
        let trusted = AXIsProcessTrusted()
        print("[DEBUG] GlobalShortcutMonitor: accessibilityIsTrusted checking, result = \(trusted)")
        if trusted { return true }
        guard prompt else { return false }

        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        return AXIsProcessTrustedWithOptions(options)
    }

    private func handleFlagsChanged(_ event: NSEvent) {
        // Track Fn double tap
        let fnIsPressed = event.modifierFlags.contains(.function)
        if fnIsPressed != fnWasPressed {
            fnWasPressed = fnIsPressed
            print("[DEBUG] GlobalShortcutMonitor: Fn state changed, pressed = \(fnIsPressed)")
            if fnIsPressed {
                let now = Date()
                if let lastFnTapAt, now.timeIntervalSince(lastFnTapAt) <= doubleTapInterval {
                    self.lastFnTapAt = nil
                    
                    let triggerNow = Date()
                    if let lastTriggered = self.lastTriggeredAt, triggerNow.timeIntervalSince(lastTriggered) < triggerThrottleInterval {
                        print("[DEBUG] GlobalShortcutMonitor: Throttled duplicate Fn trigger.")
                        return
                    }
                    self.lastTriggeredAt = triggerNow
                    
                    print("[DEBUG] GlobalShortcutMonitor: Fn double tap detected! Triggering handler...")
                    DispatchQueue.main.async { self.handler() }
                } else {
                    self.lastFnTapAt = now
                }
            }
        }

        // Track Control double tap
        let controlIsPressed = event.modifierFlags.contains(.control)
        if controlIsPressed != controlWasPressed {
            controlWasPressed = controlIsPressed
            print("[DEBUG] GlobalShortcutMonitor: Control state changed, pressed = \(controlIsPressed)")
            if controlIsPressed {
                let now = Date()
                if let lastControlTapAt, now.timeIntervalSince(lastControlTapAt) <= doubleTapInterval {
                    self.lastControlTapAt = nil
                    
                    let triggerNow = Date()
                    if let lastTriggered = self.lastTriggeredAt, triggerNow.timeIntervalSince(lastTriggered) < triggerThrottleInterval {
                        print("[DEBUG] GlobalShortcutMonitor: Throttled duplicate Control trigger.")
                        return
                    }
                    self.lastTriggeredAt = triggerNow
                    
                    print("[DEBUG] GlobalShortcutMonitor: Control double tap detected! Triggering handler...")
                    DispatchQueue.main.async { self.handler() }
                } else {
                    self.lastControlTapAt = now
                }
            }
        }
    }
}
