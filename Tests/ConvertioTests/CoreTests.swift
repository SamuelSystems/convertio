import XCTest
@testable import ConvertioCore

final class CoreTests: XCTestCase {
    func testShakeDetected() {
        var d = ShakeDetector()
        var fired = false
        let xs: [CGFloat] = [0, 50, 0, 50, 0, 50, 0, 50, 0]
        for (i, x) in xs.enumerated() { if d.add(x: x, at: Double(i) * 0.08) { fired = true } }
        XCTAssertTrue(fired)
    }
    func testNoShakeOnStraightLine() {
        var d = ShakeDetector()
        for i in 0..<100 { XCTAssertFalse(d.add(x: CGFloat(i * 10), at: Double(i) * 0.01)) }
    }
    func testKinds() {
        XCTAssertEqual(MediaKind.of(URL(fileURLWithPath: "/a/b.JPG")), .image)
        XCTAssertEqual(MediaKind.of(URL(fileURLWithPath: "/a/b.mp4")), .video)
        XCTAssertEqual(MediaKind.of(URL(fileURLWithPath: "/a/b.mp3")), .audio)
        XCTAssertNil(MediaKind.of(URL(fileURLWithPath: "/a/b.txt")))
    }
    func testFormatsForVideoIncludeAudio() {
        let f = Format.available(for: [URL(fileURLWithPath: "/a/b.mp4")])
        XCTAssertTrue(f.contains { $0.id == "aud-mp3" } && f.contains { $0.id == "vid-webm" })
        XCTAssertFalse(f.contains { $0.kind == .image })
    }
    func testNamingCollision() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let src = dir.appendingPathComponent("x.png"); try Data().write(to: src)
        XCTAssertEqual(OutputNaming.destination(for: src, ext: "jpg").lastPathComponent, "x.jpg")
        try Data().write(to: dir.appendingPathComponent("x.jpg"))
        XCTAssertEqual(OutputNaming.destination(for: src, ext: "jpg").lastPathComponent, "x 2.jpg")
    }
    func testImageConversion() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let src = dir.appendingPathComponent("t.png")
        try Data(base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==")!.write(to: src)
        let out = try await Converter.convert(src, to: Format.all.first { $0.id == "img-jpg" }!)
        XCTAssertTrue(FileManager.default.fileExists(atPath: out.path))
    }
}

final class PrefsTests: XCTestCase {
    func testHiddenFormatsFiltered() {
        let old = Preferences.hiddenFormats
        defer { Preferences.hiddenFormats = old }
        Preferences.hiddenFormats = ["img-webp"]
        let f = Format.available(for: [URL(fileURLWithPath: "/a/b.png")])
        XCTAssertFalse(f.contains { $0.id == "img-webp" })
        XCTAssertTrue(f.contains { $0.id == "img-jpg" })
    }
    func testSensitivityMapping() {
        let old = Preferences.sensitivity
        defer { Preferences.sensitivity = old }
        Preferences.sensitivity = .high
        XCTAssertEqual(Preferences.makeShakeDetector().reversalsNeeded, 3)
        Preferences.sensitivity = .low
        XCTAssertEqual(Preferences.makeShakeDetector().reversalsNeeded, 5)
    }
}
