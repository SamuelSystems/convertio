import XCTest
@testable import ConvertioCore

final class MediaTests: XCTestCase {
    func fixture() throws -> URL {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let out = dir.appendingPathComponent("a.mp4")
        let p = Process()
        p.executableURL = FFmpeg.binary()
        p.arguments = ["-loglevel","error","-f","lavfi","-i","testsrc=d=1:s=160x120:r=10","-f","lavfi","-i","sine=d=1","-shortest",out.path]
        try p.run(); p.waitUntilExit()
        return out
    }
    func testVideoTargets() async throws {
        guard FFmpeg.binary() != nil else { throw XCTSkip("no ffmpeg") }
        let src = try fixture()
        for id in ["vid-mov", "vid-webm", "vid-gif", "aud-m4a", "aud-mp3", "aud-wav"] {
            let f = Format.all.first { $0.id == id }!
            let out = try await Converter.convert(src, to: f)
            let size = (try FileManager.default.attributesOfItem(atPath: out.path)[.size] as? Int) ?? 0
            XCTAssertGreaterThan(size, 0, id)
        }
    }
}
