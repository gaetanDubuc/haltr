import SwiftUI
import UserNotifications
import WatchKit

struct TimerView: View {
    @State private var timer = RestTimer()
    @State private var showCustom = false
    @State private var minutes = 2
    @State private var seconds = 0

    private let presets: [TimeInterval] = [30, 60, 90, 120, 180, 300]

    var body: some View {
        Group {
            if timer.isIdle { presetGrid } else { running }
        }
        .navigationTitle("Minuteur")
        .task { _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) }
        .task(id: timer.endDate) {
            guard let end = timer.endDate else { return }
            try? await Task.sleep(for: .seconds(end.timeIntervalSinceNow))
            guard !Task.isCancelled, timer.endDate == end else { return }
            WKInterfaceDevice.current().play(.notification)
            timer.cancel()
        }
        .sheet(isPresented: $showCustom) { customPicker }
    }

    private var presetGrid: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(), GridItem()]) {
                ForEach(presets, id: \.self) { d in
                    Button(format(d)) { start(d) }
                        .font(.title3.monospacedDigit())
                }
                Button("Perso") { showCustom = true }
            }
        }
    }

    private var customPicker: some View {
        VStack {
            HStack {
                Picker("min", selection: $minutes) {
                    ForEach(0..<60, id: \.self) { Text("\($0)") }
                }
                Picker("sec", selection: $seconds) {
                    ForEach(Array(stride(from: 0, to: 60, by: 5)), id: \.self) { Text(String(format: "%02d", $0)) }
                }
            }
            .pickerStyle(.wheel)
            Button("Démarrer") {
                showCustom = false
                start(TimeInterval(minutes * 60 + seconds))
            }
            .tint(.orange)
            .disabled(minutes == 0 && seconds == 0)
        }
    }

    private var running: some View {
        VStack {
            TimelineView(.animation(paused: timer.isPaused)) { context in
                let left = timer.remaining(at: context.date)
                ZStack {
                    Circle().stroke(.orange.opacity(0.25), lineWidth: 6)
                    Circle()
                        .trim(from: 0, to: timer.duration > 0 ? left / timer.duration : 0)
                        .stroke(.orange, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text(format(left.rounded(.up)))
                        .font(.title.monospacedDigit())
                }
                .padding(4)
            }
            HStack {
                Button("Annuler") { cancel() }
                Button(timer.isPaused ? "Reprendre" : "Pause") { togglePause() }
                    .tint(.orange)
            }
        }
    }

    private func start(_ duration: TimeInterval) {
        timer.start(duration)
        scheduleNotification()
    }

    private func togglePause() {
        if timer.isPaused {
            timer.resume()
            scheduleNotification()
        } else {
            timer.pause()
            UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        }
    }

    private func cancel() {
        timer.cancel()
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    // Fires if the app is in the background when the rest ends.
    private func scheduleNotification() {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        let content = UNMutableNotificationContent()
        content.title = "Repos terminé"
        content.body = "Série suivante 💪"
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, timer.remaining()), repeats: false)
        center.add(UNNotificationRequest(identifier: "rest", content: content, trigger: trigger))
    }

    private func format(_ t: TimeInterval) -> String {
        Duration.seconds(t).formatted(.time(pattern: .minuteSecond))
    }
}
