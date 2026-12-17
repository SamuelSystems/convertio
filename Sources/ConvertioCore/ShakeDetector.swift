import Foundation
import CoreGraphics

/// Detects a left-right shake from a stream of cursor x positions.
public struct ShakeDetector {
    public var minTravel: CGFloat
    public var reversalsNeeded: Int
    public var window: TimeInterval

    private var direction = 0
    private var extreme: CGFloat = 0
    private var reversals: [TimeInterval] = []

    public init(minTravel: CGFloat = 35, reversalsNeeded: Int = 4, window: TimeInterval = 0.8) {
        self.minTravel = minTravel; self.reversalsNeeded = reversalsNeeded; self.window = window
    }

    public mutating func reset() { direction = 0; reversals.removeAll() }

    /// Feed a sample; returns true when a shake completes.
    public mutating func add(x: CGFloat, at t: TimeInterval) -> Bool {
        if direction == 0 {
            if reversals.isEmpty && extreme == 0 { extreme = x }
            let dx = x - extreme
            if abs(dx) >= minTravel { direction = dx > 0 ? 1 : -1; extreme = x }
            return false
        }
        if (x - extreme) * CGFloat(direction) > 0 {
            extreme = x                       // still moving the same way
        } else if abs(x - extreme) >= minTravel {
            direction = -direction            // reversal
            extreme = x
            reversals.append(t)
            reversals.removeAll { t - $0 > window }
            if reversals.count >= reversalsNeeded { reset(); extreme = x; return true }
        }
        return false
    }
}
