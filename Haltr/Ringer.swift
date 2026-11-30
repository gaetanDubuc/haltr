import Foundation

#if os(watchOS)
import WatchKit

/// Smart-alarm runtime session: wakes the app at `date` and rings (haptic + sound, repeating) until the user taps Stop.
@MainActor
final class Ringer: NSObject, WKExtendedRuntimeSessionDelegate {
    private var session: WKExtendedRuntimeSession?

    func schedule(at date: Date) async {
        cancel()
        let session = WKExtendedRuntimeSession()
        session.delegate = self
        session.start(at: date)
        self.session = session
        print("[Ringer] scheduled at \(date), state=\(session.state.rawValue)")
    }

    func cancel() {
        session?.invalidate()
        session = nil
    }

    nonisolated func extendedRuntimeSessionDidStart(_ session: WKExtendedRuntimeSession) {
        print("[Ringer] did start")
        session.notifyUser(hapticType: .notification) { next in
            next.pointee = .notification
            return 1.5
        }
    }

    nonisolated func extendedRuntimeSessionWillExpire(_ session: WKExtendedRuntimeSession) {}
    nonisolated func extendedRuntimeSession(_ session: WKExtendedRuntimeSession, didInvalidateWith reason: WKExtendedRuntimeSessionInvalidationReason, error: Error?) {
        print("[Ringer] invalidated reason=\(reason.rawValue) error=\(String(describing: error))")
    }
}

#else
import AlarmKit
import SwiftUI

struct RestAlarm: AlarmMetadata {}

/// System alarm (AlarmKit): rings like the Clock app's timer, even in silent mode or on the lock screen.
@MainActor
final class Ringer {
    private var alarmID: UUID?

    func schedule(at date: Date) async {
        cancel()
        guard (try? await AlarmManager.shared.requestAuthorization()) == .authorized else { return }
        let alert = AlarmPresentation.Alert(title: "Repos terminé")
        let attributes = AlarmAttributes<RestAlarm>(presentation: AlarmPresentation(alert: alert), tintColor: .orange)
        let id = UUID()
        alarmID = id
        _ = try? await AlarmManager.shared.schedule(id: id, configuration: .alarm(schedule: .fixed(date), attributes: attributes))
    }

    func cancel() {
        if let alarmID { try? AlarmManager.shared.cancel(id: alarmID) }
        alarmID = nil
    }
}
#endif
