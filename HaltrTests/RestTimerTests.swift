import Foundation
import Testing
@testable import Haltr

@MainActor
struct RestTimerTests {
    @Test func countdownPauseResume() {
        let t0 = Date(timeIntervalSince1970: 0)
        let timer = RestTimer()
        #expect(timer.isIdle)

        timer.start(90, now: t0)
        #expect(timer.remaining(at: t0 + 30) == 60)

        timer.pause(now: t0 + 30)
        #expect(timer.isPaused)
        #expect(timer.remaining(at: t0 + 1000) == 60) // frozen while paused

        timer.resume(now: t0 + 100)
        #expect(timer.remaining(at: t0 + 110) == 50)
        #expect(timer.remaining(at: t0 + 500) == 0) // never negative

        timer.cancel()
        #expect(timer.isIdle)
    }
}
