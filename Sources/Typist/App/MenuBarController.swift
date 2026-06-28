import AppKit

@MainActor
final class MenuBarController: NSObject {
    private let controller: TypistController
    private var statusItem: NSStatusItem?
    private weak var startMenuItem: NSMenuItem?
    private weak var stopMenuItem: NSMenuItem?
    private weak var lastSnippetMenuItem: NSMenuItem?

    init(controller: TypistController) {
        self.controller = controller
    }

    func setup() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.title = "Typist"
        item.button?.image = NSImage(systemSymbolName: "mic.fill", accessibilityDescription: "Typist")
        item.button?.imagePosition = .imageLeading

        let menu = NSMenu()
        let start = NSMenuItem(title: "Start Recording", action: #selector(startRecording), keyEquivalent: "")
        let stop = NSMenuItem(title: "Stop Recording", action: #selector(stopRecording), keyEquivalent: "")
        let lastSnippet = NSMenuItem(title: "Show Last Snippet", action: #selector(showLastSnippet), keyEquivalent: "")
        menu.addItem(start)
        menu.addItem(stop)
        menu.addItem(NSMenuItem.separator())
        menu.addItem(lastSnippet)
        menu.addItem(NSMenuItem(title: "History", action: #selector(showHistory), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "Settings", action: #selector(showSettings), keyEquivalent: ","))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(quit), keyEquivalent: "q"))

        for menuItem in menu.items {
            menuItem.target = self
        }

        item.menu = menu
        statusItem = item
        startMenuItem = start
        stopMenuItem = stop
        lastSnippetMenuItem = lastSnippet
        updateMenuState()
    }

    func updateMenuState() {
        let isListening: Bool
        if case .listening = controller.state {
            isListening = true
        } else {
            isListening = false
        }
        startMenuItem?.isEnabled = !isListening && controller.state != .transcribing
        stopMenuItem?.isEnabled = isListening
        lastSnippetMenuItem?.isEnabled = controller.lastSnippet != nil
    }

    @objc private func startRecording() {
        controller.startRecording()
    }

    @objc private func stopRecording() {
        controller.stopRecording()
    }

    @objc private func showLastSnippet() {
        WindowCoordinator.shared.showSnippet(controller: controller)
    }

    @objc private func showHistory() {
        WindowCoordinator.shared.showHistory(controller: controller)
    }

    @objc private func showSettings() {
        WindowCoordinator.shared.showSettings(controller: controller)
    }

    @objc private func quit() {
        NSApplication.shared.terminate(nil)
    }
}
