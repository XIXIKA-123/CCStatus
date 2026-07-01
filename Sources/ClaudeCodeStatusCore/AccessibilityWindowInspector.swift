import AppKit
import ApplicationServices
import Foundation

public struct AccessibilityWindowInspector {
    public init() {}

    public var isAuthorized: Bool {
        AXIsProcessTrusted()
    }

    public func requestAuthorization() {
        let options = [
            "AXTrustedCheckOptionPrompt": true
        ] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    public func observeWindows() -> [ObservedWindow] {
        probeWindows().windows
    }

    public func probeWindows() -> WindowProbeResult {
        guard isAuthorized else {
            return WindowProbeResult(
                authorized: false,
                windows: [],
                errorSummary: "Claude process detected; grant Accessibility for project and window status"
            )
        }

        let windows = NSWorkspace.shared.runningApplications
            .filter(shouldInspect)
            .flatMap { app in
            observedWindows(for: app)
        }
        .filter { window in
            let text = "\(window.appName) \(window.title)".lowercased()
            return text.contains("claude")
                || terminalAppNames.contains(window.appName)
                || editorAppNames.contains(window.appName)
        }

        return WindowProbeResult(
            authorized: true,
            windows: windows,
            errorSummary: nil
        )
    }

    private func shouldInspect(_ app: NSRunningApplication) -> Bool {
        let appName = app.localizedName ?? ""
        let bundleIdentifier = app.bundleIdentifier?.lowercased() ?? ""

        return terminalAppNames.contains(appName)
            || editorAppNames.contains(appName)
            || appName.lowercased().contains("claude")
            || bundleIdentifier.contains("terminal")
            || bundleIdentifier.contains("iterm")
            || bundleIdentifier.contains("ghostty")
            || bundleIdentifier.contains("wezterm")
            || bundleIdentifier.contains("alacritty")
            || bundleIdentifier.contains("tabby")
            || bundleIdentifier.contains("vscode")
            || bundleIdentifier.contains("cursor")
            || bundleIdentifier.contains("zed")
            || bundleIdentifier.contains("com.microsoft.vscode")
            || bundleIdentifier.contains("com.todesktop.")
            || bundleIdentifier.contains("com.mitchellh.ghostty")
            || bundleIdentifier.contains("com.googlecode.iterm2")
            || bundleIdentifier.contains("com.github.wez")
    }

    private func observedWindows(for app: NSRunningApplication) -> [ObservedWindow] {
        guard let appName = app.localizedName else {
            return []
        }

        let element = AXUIElementCreateApplication(app.processIdentifier)
        var rawWindows: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(
            element,
            kAXWindowsAttribute as CFString,
            &rawWindows
        )

        guard result == .success, let windows = rawWindows as? [AXUIElement] else {
            return []
        }

        return windows.compactMap { window in
            var rawTitle: CFTypeRef?
            let result = AXUIElementCopyAttributeValue(
                window,
                kAXTitleAttribute as CFString,
                &rawTitle
            )

            guard result == .success,
                  let title = rawTitle as? String,
                  !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                return nil
            }

            return ObservedWindow(appName: appName, title: title)
        }
    }

    private let terminalAppNames: Set<String> = [
        "Terminal",
        "iTerm2",
        "Ghostty",
        "Warp",
        "WezTerm",
        "Alacritty",
        "Tabby",
        "Hyper"
    ]

    private let editorAppNames: Set<String> = [
        "Visual Studio Code",
        "Code",
        "Code - Insiders",
        "Cursor",
        "Trae",
        "Zed"
    ]
}
