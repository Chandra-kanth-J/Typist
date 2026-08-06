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

    func pasteTextDirectly(_ text: String, targetApplication: NSRunningApplication?) async -> Bool {
        guard accessibilityIsTrusted() else { return false }

        // Check if an editable text area is actually focused
        guard isTextBoxFocused() else {
            print("[DEBUG] PasteService: No active text field is focused. Skipping direct paste.")
            return false
        }

        if let targetApplication, !targetApplication.isTerminated {
            targetApplication.activate(options: [.activateIgnoringOtherApps])
            try? await Task.sleep(nanoseconds: 180_000_000)
        }

        let pasteboard = NSPasteboard.general
        
        // Backup existing pasteboard items
        var backedUpItems: [NSPasteboardItem] = []
        if let items = pasteboard.pasteboardItems {
            for item in items {
                let newItem = NSPasteboardItem()
                for type in item.types {
                    if let data = item.data(forType: type) {
                        newItem.setData(data, forType: type)
                    }
                }
                backedUpItems.append(newItem)
            }
        }

        // Set the new text to the clipboard
        pasteboard.clearContents()
        pasteboard.declareTypes([.string], owner: nil)
        let copySuccess = pasteboard.setString(text, forType: .string)
        
        guard copySuccess else { return false }

        // Post Command+V
        guard let source = CGEventSource(stateID: .hidSystemState) else { return false }
        guard let keyDown = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: true) else { return false }
        guard let keyUp = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: false) else { return false }
        
        keyDown.flags = .maskCommand
        keyUp.flags = .maskCommand
        
        keyDown.post(tap: .cghidEventTap)
        try? await Task.sleep(nanoseconds: 40_000_000)
        keyUp.post(tap: .cghidEventTap)

        // Wait a short duration for the receiving application to process the paste event before restoring clipboard
        try? await Task.sleep(nanoseconds: 160_000_000)

        // Restore the original clipboard items
        pasteboard.clearContents()
        if !backedUpItems.isEmpty {
            for item in backedUpItems {
                pasteboard.writeObjects([item])
            }
        }

        return true
    }

    func isTextBoxFocused() -> Bool {
        guard accessibilityIsTrusted() else { return false }
        
        let systemWideElement = AXUIElementCreateSystemWide()
        var focusedElement: AnyObject?
        let result = AXUIElementCopyAttributeValue(systemWideElement, kAXFocusedUIElementAttribute as CFString, &focusedElement)
        
        guard result == .success, let element = focusedElement as! AXUIElement? else {
            return false
        }
        
        // 1. Check the UI element role
        var roleValue: AnyObject?
        AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &roleValue)
        if let role = roleValue as? String {
            let lowerRole = role.lowercased()
            
            // Explicitly allowed roles (known text/edit fields, web areas, groups, cells)
            if lowerRole.contains("text") || 
               lowerRole.contains("editor") || 
               lowerRole.contains("combobox") || 
               lowerRole.contains("webarea") || 
               lowerRole.contains("group") || 
               lowerRole.contains("cell") {
                return true
            }
            
            // Explicitly blocked roles (definitely not editable UI controls)
            let blockedRoles = [
                "button", "image", "menu", "menubar", "menuitem", "scrollbar", 
                "slider", "toolbar", "splitter", "progressindicator", "colorwell",
                "tab", "tabgroup", "checkbox", "radio", "popover", "sheet", "drawer"
            ]
            if blockedRoles.contains(where: { lowerRole.contains($0) }) {
                return false
            }
        }
        
        // 2. Check if the element supports text selection/editing attributes
        var attributeNames: CFArray?
        let attributesResult = AXUIElementCopyAttributeNames(element, &attributeNames)
        if attributesResult == .success, let names = attributeNames as? [String] {
            if names.contains(kAXSelectedTextRangeAttribute) || 
               names.contains(kAXNumberOfCharactersAttribute) ||
               names.contains("AXSelectedTextRange") {
                return true
            }
        }
        
        // Default to true to allow pasting in web/Electron/custom input fields
        return true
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
