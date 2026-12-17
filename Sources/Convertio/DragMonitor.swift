import AppKit
import ConvertioCore

/// Watches global mouse drags that carry files and fires `onShake` when the user shakes.
@MainActor
final class DragMonitor {
    var onShake: (([URL], CGPoint) -> Void)?
    var onDragEnded: (() -> Void)?

    private var detector = ShakeDetector()
    private var monitors: [Any] = []
    private let dragBoard = NSPasteboard(name: .drag)
    private var lastChange = -1
    private var dragURLs: [URL] = []
    private var fired = false

    func start() {
        let m1 = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseDragged) { [weak self] e in
            MainActor.assumeIsolated { self?.dragged(e) }
        }
        let m2 = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseUp) { [weak self] _ in
            MainActor.assumeIsolated { self?.ended() }
        }
        monitors = [m1, m2].compactMap { $0 }
    }

    private func refreshURLs() {
        guard dragBoard.changeCount != lastChange else { return }
        lastChange = dragBoard.changeCount
        let urls = dragBoard.readObjects(forClasses: [NSURL.self],
                                         options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? []
        dragURLs = urls.filter { MediaKind.of($0) != nil }
        detector = Preferences.makeShakeDetector(); fired = false
    }

    private func dragged(_ e: NSEvent) {
        refreshURLs()
        guard !dragURLs.isEmpty, !fired else { return }
        let p = NSEvent.mouseLocation
        if detector.add(x: p.x, at: e.timestamp) {
            fired = true
            onShake?(dragURLs, p)
        }
    }

    private func ended() {
        detector.reset(); fired = false; dragURLs = []; lastChange = -1
        onDragEnded?()
    }
}
