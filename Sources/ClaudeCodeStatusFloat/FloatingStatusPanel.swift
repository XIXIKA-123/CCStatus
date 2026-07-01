import AppKit
import SwiftUI

@MainActor
final class FloatingStatusPanel: NSPanel {
    private static let frameDefaultsKey = "FloatingStatusPanelFrame"

    init(rootView: FloatingDashboardView) {
        let initialFrame = Self.restoredFrame()
        super.init(
            contentRect: initialFrame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        isMovableByWindowBackground = true
        hidesOnDeactivate = false
        titleVisibility = .hidden
        titlebarAppearsTransparent = true

        let hostingView = NSHostingView(rootView: rootView)
        hostingView.frame = initialFrame
        hostingView.autoresizingMask = [.width, .height]
        hostingView.wantsLayer = true
        hostingView.layer?.cornerRadius = 12
        hostingView.layer?.masksToBounds = true
        contentView = hostingView

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(persistPanelFrame),
            name: NSWindow.didMoveNotification,
            object: self
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(persistPanelFrame),
            name: NSWindow.didResizeNotification,
            object: self
        )
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    override var canBecomeKey: Bool {
        false
    }

    override var canBecomeMain: Bool {
        false
    }

    @objc private func persistPanelFrame() {
        UserDefaults.standard.set(NSStringFromRect(frame), forKey: Self.frameDefaultsKey)
    }

    private static func restoredFrame() -> NSRect {
        let defaultFrame = NSRect(x: 120, y: 680, width: 220, height: 44)
        guard let saved = UserDefaults.standard.string(forKey: frameDefaultsKey) else {
            return clampedToVisibleScreen(defaultFrame)
        }

        let restored = NSRectFromString(saved)
        guard restored.width > 0, restored.height > 0 else {
            return clampedToVisibleScreen(defaultFrame)
        }

        return clampedToVisibleScreen(restored)
    }

    private static func clampedToVisibleScreen(_ frame: NSRect) -> NSRect {
        let screens = NSScreen.screens
        guard !screens.isEmpty else {
            return frame
        }

        if screens.contains(where: { $0.visibleFrame.intersects(frame) }) {
            return frame
        }

        let target = NSScreen.main?.visibleFrame ?? screens[0].visibleFrame
        return NSRect(
            x: target.maxX - frame.width - 24,
            y: target.maxY - frame.height - 24,
            width: frame.width,
            height: frame.height
        )
    }
}
