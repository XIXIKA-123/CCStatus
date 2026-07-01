import AppKit
import ClaudeCodeStatusCore
import SwiftUI

@main
struct ClaudeCodeStatusFloatApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let viewModel = DashboardViewModel()
    private let windowInspector = AccessibilityWindowInspector()
    private let pollingService = StatusPollingService()

    private var statusItem: NSStatusItem?
    private var panel: FloatingStatusPanel?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        configureStatusItem()
        showPanel()
        pollingService.start { [weak self] snapshot in
            self?.viewModel.snapshot = snapshot
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        pollingService.stop()
    }

    private func configureStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.title = "CC"
        item.button?.toolTip = "Claude Code Status"
        item.menu = makeMenu()
        statusItem = item
    }

    private func makeMenu() -> NSMenu {
        let menu = NSMenu()
        menu.addItem(NSMenuItem(
            title: "Show / Hide",
            action: #selector(togglePanelVisibility),
            keyEquivalent: ""
        ))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(
            title: "Request Accessibility Permission",
            action: #selector(requestAccessibilityPermission),
            keyEquivalent: ""
        ))
        menu.addItem(NSMenuItem(
            title: "Launch at Login",
            action: #selector(toggleLaunchAtLogin),
            keyEquivalent: ""
        ))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(
            title: "Quit",
            action: #selector(quit),
            keyEquivalent: "q"
        ))
        return menu
    }

    private func showPanel() {
        if panel == nil {
            let rootView = FloatingDashboardView(viewModel: viewModel)
            panel = FloatingStatusPanel(rootView: rootView)
        }

        panel?.orderFrontRegardless()
    }

    @objc private func togglePanelVisibility() {
        guard let panel else {
            showPanel()
            return
        }

        panel.isVisible ? panel.orderOut(nil) : panel.orderFrontRegardless()
    }

    @objc private func requestAccessibilityPermission() {
        windowInspector.requestAuthorization()
        pollingService.pollNow()
    }

    @objc private func toggleLaunchAtLogin() {
        LaunchAtLoginController.toggle()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
