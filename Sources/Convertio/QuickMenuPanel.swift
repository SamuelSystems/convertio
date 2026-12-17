import AppKit
import SwiftUI
import ConvertioCore
import UserNotifications

@MainActor
final class QuickMenuPanel {
    private var panel: NSPanel?
    private var poll: Timer?
    private var urls: [URL] = []

    func show(urls: [URL], at p: CGPoint) {
        close()
        self.urls = urls
        let formats = Format.available(for: urls)
        guard !formats.isEmpty else { return }

        let view = QuickMenuView(formats: formats) { [weak self] f in self?.drop(on: f) }
        let host = NSHostingView(rootView: view)
        let size = host.fittingSize
        let panel = NSPanel(contentRect: NSRect(origin: .zero, size: size),
                            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.contentView = host
        panel.isOpaque = false; panel.backgroundColor = .clear; panel.hasShadow = true
        panel.level = .popUpMenu
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.isMovableByWindowBackground = false

        var origin = CGPoint(x: p.x - size.width / 2, y: p.y - size.height / 2)
        if let s = NSScreen.screens.first(where: { $0.frame.contains(p) }) ?? NSScreen.main {
            origin.x = min(max(origin.x, s.visibleFrame.minX + 8), s.visibleFrame.maxX - size.width - 8)
            origin.y = min(max(origin.y, s.visibleFrame.minY + 8), s.visibleFrame.maxY - size.height - 8)
        }
        panel.setFrameOrigin(origin)
        panel.orderFrontRegardless()
        self.panel = panel
    }

    /// Called when the mouse is released anywhere; give the drop handler a moment first.
    func dismissSoon() {
        guard panel != nil else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in self?.close() }
    }

    func close() { panel?.orderOut(nil); panel = nil }

    private func drop(on f: Format) {
        let files = urls
        close()
        Task.detached {
            var done: [URL] = [], failed = 0
            await withTaskGroup(of: URL?.self) { group in
                for u in files where MediaKind.of(u).map(f.accepts) == true {
                    group.addTask { try? await Converter.convert(u, to: f) }
                }
                for await r in group { if let r { done.append(r) } else { failed += 1 } }
            }
            await Self.notify(done: done, failed: failed, format: f)
        }
    }

    nonisolated static func notify(done: [URL], failed: Int, format: Format) async {
        guard Bundle.main.bundleIdentifier != nil else { return }
        let c = UNMutableNotificationContent()
        c.title = failed == 0 ? "Convertito in \(format.label)" : "Conversione parziale"
        c.body = "\(done.count) file OK" + (failed > 0 ? ", \(failed) falliti" : "")
        try? await UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: UUID().uuidString, content: c, trigger: nil))
    }
}
