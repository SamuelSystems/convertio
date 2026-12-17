import Foundation

public enum OutputNaming {
    /// `<dir>/<name>.<ext>`; if taken (or equals source) appends " 2", " 3"...
    public static func destination(for source: URL, ext: String, fm: FileManager = .default) -> URL {
        let dir = source.deletingLastPathComponent()
        let base = source.deletingPathExtension().lastPathComponent
        var candidate = dir.appendingPathComponent(base).appendingPathExtension(ext)
        var n = 2
        while fm.fileExists(atPath: candidate.path) {
            candidate = dir.appendingPathComponent("\(base) \(n)").appendingPathExtension(ext)
            n += 1
        }
        return candidate
    }
}
