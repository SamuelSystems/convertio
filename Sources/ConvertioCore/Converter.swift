import Foundation
import ImageIO
import AVFoundation
import UniformTypeIdentifiers

public enum Converter {
    /// Converts `source` to `format`, writing next to the original. Returns output URL.
    public static func convert(_ source: URL, to format: Format) async throws -> URL {
        guard let kind = MediaKind.of(source), format.accepts(kind) else {
            throw ConvertError.unsupported(source.lastPathComponent)
        }
        let dest = OutputNaming.destination(for: source, ext: format.ext)
        switch format.engine {
        case .imageIO: try convertImage(source, to: dest, format: format)
        case .avFoundation: try await convertAV(source, to: dest, format: format)
        case .ffmpeg: try await FFmpeg.run(source, to: dest, format: format)
        }
        return dest
    }

    // MARK: ImageIO
    static func convertImage(_ src: URL, to dest: URL, format: Format) throws {
        let uti: UTType = switch format.ext {
        case "jpg": .jpeg
        case "png": .png
        case "heic": .heic
        case "tiff": .tiff
        case "gif": .gif
        default: .png
        }
        guard let isrc = CGImageSourceCreateWithURL(src as CFURL, nil),
              let out = CGImageDestinationCreateWithURL(dest as CFURL, uti.identifier as CFString, 1, nil)
        else { throw ConvertError.failed(src.lastPathComponent) }
        let props = CGImageSourceCopyPropertiesAtIndex(isrc, 0, nil)
        var opts = (props as? [CFString: Any]) ?? [:]
        opts[kCGImageDestinationLossyCompressionQuality] = Preferences.imageQuality
        // JPEG has no alpha: ImageIO flattens against black; fine for v1.
        CGImageDestinationAddImageFromSource(out, isrc, 0, opts as CFDictionary)
        guard CGImageDestinationFinalize(out) else { throw ConvertError.failed(dest.lastPathComponent) }
    }

    // MARK: AVFoundation
    static func convertAV(_ src: URL, to dest: URL, format: Format) async throws {
        let asset = AVURLAsset(url: src)
        let (preset, type): (String, AVFileType) = switch format.ext {
        case "mp4": (AVAssetExportPresetHighestQuality, .mp4)
        case "mov": (AVAssetExportPresetHighestQuality, .mov)
        default: (AVAssetExportPresetAppleM4A, .m4a)
        }
        guard let session = AVAssetExportSession(asset: asset, presetName: preset) else {
            throw ConvertError.failed("preset")
        }
        try await session.export(to: dest, as: type)
    }
}

enum FFmpeg {
    static func binary() -> URL? {
        let candidates = [Bundle.main.url(forResource: "ffmpeg", withExtension: nil)?.path,
                          "/opt/homebrew/bin/ffmpeg", "/usr/local/bin/ffmpeg"].compactMap { $0 }
        return candidates.first { FileManager.default.isExecutableFile(atPath: $0) }.map(URL.init(fileURLWithPath:))
    }

    static func args(_ src: URL, _ dest: URL, _ f: Format) -> [String] {
        var a = ["-y", "-i", src.path]
        switch f.id {
        case "img-webp": a += ["-quality", String(Int(Preferences.imageQuality * 100))]
        case "vid-webm": a += ["-c:v", "libvpx-vp9", "-crf", "32", "-b:v", "0", "-c:a", "libopus"]
        case "vid-mkv": a += ["-c", "copy"]
        case "vid-gif": a += ["-vf", "fps=12,scale=480:-1:flags=lanczos", "-an"]
        case "aud-mp3": a += ["-vn", "-codec:a", "libmp3lame", "-q:a", "2"]
        case "aud-ogg": a += ["-vn", "-codec:a", "libvorbis", "-q:a", "5"]
        case "aud-flac", "aud-wav", "aud-aiff": a += ["-vn"]
        default: break
        }
        return a + [dest.path]
    }

    static func run(_ src: URL, to dest: URL, format: Format) async throws {
        guard let bin = binary() else { throw ConvertError.ffmpegMissing }
        try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, Error>) in
            let p = Process()
            p.executableURL = bin
            p.arguments = args(src, dest, format)
            let err = Pipe()
            p.standardError = err; p.standardOutput = FileHandle.nullDevice
            p.terminationHandler = { proc in
                if proc.terminationStatus == 0 { c.resume() } else {
                    try? FileManager.default.removeItem(at: dest)
                    let msg = String(data: err.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
                    c.resume(throwing: ConvertError.failed(String(msg.suffix(300))))
                }
            }
            do { try p.run() } catch { c.resume(throwing: error) }
        }
    }
}
