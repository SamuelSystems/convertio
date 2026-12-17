import Foundation
import UniformTypeIdentifiers

public enum MediaKind: String, CaseIterable {
    case image, video, audio

    public static func of(_ url: URL) -> MediaKind? {
        guard let t = UTType(filenameExtension: url.pathExtension.lowercased()) else { return nil }
        if t.conforms(to: .image) { return .image }
        if t.conforms(to: .movie) || t.conforms(to: .video) { return .video }
        if t.conforms(to: .audio) { return .audio }
        return nil
    }
}

public enum Engine { case imageIO, avFoundation, ffmpeg }

public struct Format: Hashable, Identifiable {
    public let id: String
    public let label: String
    public let ext: String
    public let kind: MediaKind      // kind of the produced file
    public let engine: Engine

    /// Source kinds this format can be produced from.
    public func accepts(_ source: MediaKind) -> Bool {
        switch (source, kind) {
        case (.image, .image), (.audio, .audio), (.video, .video), (.video, .audio): return true
        default: return false
        }
    }

    public static let all: [Format] = [
        Format(id: "img-jpg", label: "JPG", ext: "jpg", kind: .image, engine: .imageIO),
        Format(id: "img-png", label: "PNG", ext: "png", kind: .image, engine: .imageIO),
        Format(id: "img-heic", label: "HEIC", ext: "heic", kind: .image, engine: .imageIO),
        Format(id: "img-tiff", label: "TIFF", ext: "tiff", kind: .image, engine: .imageIO),
        Format(id: "img-gif", label: "GIF", ext: "gif", kind: .image, engine: .imageIO),
        Format(id: "img-webp", label: "WebP", ext: "webp", kind: .image, engine: .ffmpeg),
        Format(id: "vid-mp4", label: "MP4", ext: "mp4", kind: .video, engine: .avFoundation),
        Format(id: "vid-mov", label: "MOV", ext: "mov", kind: .video, engine: .avFoundation),
        Format(id: "vid-webm", label: "WebM", ext: "webm", kind: .video, engine: .ffmpeg),
        Format(id: "vid-mkv", label: "MKV", ext: "mkv", kind: .video, engine: .ffmpeg),
        Format(id: "vid-gif", label: "GIF", ext: "gif", kind: .video, engine: .ffmpeg),
        Format(id: "aud-m4a", label: "M4A", ext: "m4a", kind: .audio, engine: .avFoundation),
        Format(id: "aud-mp3", label: "MP3", ext: "mp3", kind: .audio, engine: .ffmpeg),
        Format(id: "aud-wav", label: "WAV", ext: "wav", kind: .audio, engine: .ffmpeg),
        Format(id: "aud-aiff", label: "AIFF", ext: "aiff", kind: .audio, engine: .ffmpeg),
        Format(id: "aud-flac", label: "FLAC", ext: "flac", kind: .audio, engine: .ffmpeg),
        Format(id: "aud-ogg", label: "OGG", ext: "ogg", kind: .audio, engine: .ffmpeg),
    ]

    /// Formats worth showing for a set of dragged files (union over source kinds, minus no-op same-ext).
    public static func available(for urls: [URL]) -> [Format] {
        let kinds = Set(urls.compactMap(MediaKind.of))
        let hidden = Preferences.hiddenFormats
        return all.filter { f in !hidden.contains(f.id) && kinds.contains { f.accepts($0) } }
    }

    /// Section title for UI.
    public var section: String {
        switch kind { case .image: "Foto"; case .video: "Video"; case .audio: "Audio" }
    }
}

public enum ConvertError: LocalizedError {
    case unsupported(String)
    case ffmpegMissing
    case failed(String)
    public var errorDescription: String? {
        switch self {
        case .unsupported(let s): "Non supportato: \(s)"
        case .ffmpegMissing: "ffmpeg non trovato"
        case .failed(let s): "Conversione fallita: \(s)"
        }
    }
}
