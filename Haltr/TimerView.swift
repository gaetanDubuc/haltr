import SwiftUI

struct TimerView: View {
    @State private var timer = RestTimer()
    @State private var ringer = Ringer()
    @State private var showCustom = false
    @State private var minutes = 2
    @State private var seconds = 0

    private let presets: [TimeInterval] = [30, 60, 90, 120, 180, 300]

    var body: some View {
        Group {
            if timer.isIdle { presetGrid } else { running }
        }
        .navigationTitle("Minuteur")
        .task(id: timer.endDate) {
            guard let end = timer.endDate else { return }
            try? await Task.sleep(for: .seconds(end.timeIntervalSinceNow))
            guard !Task.isCancelled, timer.endDate == end else { return }
            // Ringing itself is done by the system alarm (Ringer); just reset the UI.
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
        scheduleRing()
    }

    private func togglePause() {
        if timer.isPaused {
            timer.resume()
            scheduleRing()
        } else {
            timer.pause()
            ringer.cancel()
        }
    }

    private func cancel() {
        timer.cancel()
        ringer.cancel()
    }

    private func scheduleRing() {
        guard let end = timer.endDate else { return }
        Task { await ringer.schedule(at: end) }
    }

    private func format(_ t: TimeInterval) -> String {
        Duration.seconds(t).formatted(.time(pattern: .minuteSecond))
    }
}
