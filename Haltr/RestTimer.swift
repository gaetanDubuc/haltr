import Foundation
import Observation

/// Countdown state only; based on an end date so it stays right while the app is suspended.
@MainActor @Observable
final class RestTimer {
    private(set) var duration: TimeInterval = 0
    private(set) var endDate: Date?
    private(set) var pausedRemaining: TimeInterval?

    var isIdle: Bool { endDate == nil && pausedRemaining == nil }
    var isPaused: Bool { pausedRemaining != nil }

    func remaining(at now: Date = .now) -> TimeInterval {
        if let endDate { return max(0, endDate.timeIntervalSince(now)) }
        return pausedRemaining ?? duration
    }

    func start(_ duration: TimeInterval, now: Date = .now) {
        self.duration = duration
        endDate = now + duration
        pausedRemaining = nil
    }

    func pause(now: Date = .now) {
        guard endDate != nil else { return }
        pausedRemaining = remaining(at: now)
        endDate = nil
    }

    func resume(now: Date = .now) {
        guard let pausedRemaining else { return }
        endDate = now + pausedRemaining
        self.pausedRemaining = nil
    }

    func cancel() {
        endDate = nil
        pausedRemaining = nil
    }
}
