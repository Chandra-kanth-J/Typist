import ApplicationServices
import AppKit
import Carbon
import Foundation

@MainActor
final class PasteService {
    func requestAccessibilityPermissionIfNeeded() {
        guard !AXIsProcessTrusted() else { return }
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    func pasteClipboardIntoActiveApp(_ targetApplication: NSRunningApplication?) async -> Bool {
        guard accessibilityIsTrusted() else { return false }

        if let targetApplication, !targetApplication.isTerminated {
            targetApplication.activate(options: [.activateIgnoringOtherApps])
            try? await Task.sleep(nanoseconds: 180_000_000)
        }

        guard let source = CGEventSource(stateID: .hidSystemState) else { return false }

        let keyDown = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: true)
        let keyUp = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: false)
        keyDown?.flags = .maskCommand
        keyUp?.flags = .maskCommand
        keyDown?.post(tap: .cghidEventTap)
        try? await Task.sleep(nanoseconds: 30_000_000)
        keyUp?.post(tap: .cghidEventTap)
        return keyDown != nil && keyUp != nil
    }

    private func accessibilityIsTrusted() -> Bool {
        AXIsProcessTrusted()
    }
}
