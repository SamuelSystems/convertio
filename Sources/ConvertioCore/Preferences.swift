import Foundation

public enum Sensitivity: Int, CaseIterable, Identifiable {
    case low, medium, high
    public var id: Int { rawValue }
    public var label: String { ["Bassa", "Media", "Alta"][rawValue] }
}

/// User settings, backed by UserDefaults. Read at use time so changes apply immediately.
public enum Preferences {
    static var defaults = UserDefaults.standard
    private static let sensitivityKey = "shakeSensitivity"
    private static let qualityKey = "imageQuality"
    private static let hiddenKey = "hiddenFormats"

    public static var sensitivity: Sensitivity {
        get { Sensitivity(rawValue: defaults.object(forKey: sensitivityKey) as? Int ?? 1) ?? .medium }
        set { defaults.set(newValue.rawValue, forKey: sensitivityKey) }
    }

    /// 0.5...1.0, lossy image quality (JPG/HEIC).
    public static var imageQuality: Double {
        get { defaults.object(forKey: qualityKey) as? Double ?? 0.9 }
        set { defaults.set(min(1, max(0.5, newValue)), forKey: qualityKey) }
    }

    public static var hiddenFormats: Set<String> {
        get { Set(defaults.stringArray(forKey: hiddenKey) ?? []) }
        set { defaults.set(Array(newValue).sorted(), forKey: hiddenKey) }
    }

    public static func makeShakeDetector() -> ShakeDetector {
        switch sensitivity {
        case .low: ShakeDetector(minTravel: 50, reversalsNeeded: 5, window: 0.8)
        case .medium: ShakeDetector(minTravel: 35, reversalsNeeded: 4, window: 0.8)
        case .high: ShakeDetector(minTravel: 22, reversalsNeeded: 3, window: 0.9)
        }
    }
}
