import AppKit
import SwiftUI

@main
struct TypistApp {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.regular)
        app.run()
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var settingsStore: SettingsStore!
    private var historyStore: SnippetHistoryStore!
    private var controller: TypistController!
    private var menuBarController: MenuBarController!
    private let pasteService = PasteService()
    func applicationDidFinishLaunching(_ notification: Notification) {
        settingsStore = SettingsStore()
        historyStore = SnippetHistoryStore()
        controller = TypistController(settingsStore: settingsStore, historyStore: historyStore)
        WindowCoordinator.shared.configure(settingsStore: settingsStore, historyStore: historyStore)
        menuBarController = MenuBarController(controller: controller)
        menuBarController.setup()
        controller.onStateChanged = { [weak self] in
            self?.menuBarController.updateMenuState()
        }
        controller.registerShortcut()
        pasteService.requestAccessibilityPermissionIfNeeded()
        menuBarController.updateMenuState()
        WindowCoordinator.shared.showRecorder(controller: controller)
    }
}
