import AppKit

@MainActor
final class MenuBarController: NSObject {
    private let controller: TypistController
    private var statusItem: NSStatusItem?
    private var contextMenu: NSMenu?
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
        menu.addItem(NSMenuItem(title: "Home", action: #selector(showHistory), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "Settings", action: #selector(showSettings), keyEquivalent: ","))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(quit), keyEquivalent: "q"))

        for menuItem in menu.items {
            menuItem.target = self
        }

        contextMenu = menu
        if let button = item.button {
            button.target = self
            button.action = #selector(statusBarClicked(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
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

        if let button = statusItem?.button {
            if isListening {
                let config = NSImage.SymbolConfiguration(paletteColors: [.systemRed])
                button.image = NSImage(systemSymbolName: "mic.fill", accessibilityDescription: "Typist")?
                    .withSymbolConfiguration(config)
            } else {
                button.image = NSImage(systemSymbolName: "mic.fill", accessibilityDescription: "Typist")
            }
        }
    }

    @objc private func statusBarClicked(_ sender: AnyObject?) {
        let event = NSApp.currentEvent
        let isRightClick = event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true

        if isRightClick {
            if let contextMenu {
                statusItem?.popUpMenu(contextMenu)
            }
        } else {
            WindowCoordinator.shared.toggleHistory(controller: controller)
        }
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
