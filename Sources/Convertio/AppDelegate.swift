import AppKit
import SwiftUI
import ConvertioCore
import UserNotifications

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private let monitor = DragMonitor()
    private let panel = QuickMenuPanel()

    private var prefsWindow: NSWindow?

    @objc private func openPrefs() {
        if prefsWindow == nil {
            let w = NSWindow(contentViewController: NSHostingController(rootView: PreferencesView()))
            w.title = "Preferenze Convertio"
            w.styleMask = [.titled, .closable]
            w.isReleasedWhenClosed = false
            w.center()
            prefsWindow = w
        }
        NSApp.activate(ignoringOtherApps: true)
        prefsWindow?.makeKeyAndOrderFront(nil)
    }

    func applicationDidFinishLaunching(_ n: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = NSImage(systemSymbolName: "arrow.triangle.2.circlepath", accessibilityDescription: "Convertio")
        let menu = NSMenu()
        menu.addItem(withTitle: "Scuoti dei file trascinati per convertirli", action: nil, keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "Preferenze…", action: #selector(openPrefs), keyEquivalent: ",").target = self
        menu.addItem(withTitle: "Esci", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        statusItem.menu = menu

        if Bundle.main.bundleIdentifier != nil {
            UNUserNotificationCenter.current().requestAuthorization(options: [.alert]) { _, _ in }
        }
        monitor.onShake = { [weak self] urls, point in self?.panel.show(urls: urls, at: point) }
        monitor.onDragEnded = { [weak self] in self?.panel.dismissSoon() }
        monitor.start()
    }
}
