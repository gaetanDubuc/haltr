import SwiftUI

/// Copy of Apple's Clock › Timer: presets grid + custom picker, orange ring, round Cancel / Pause buttons.
struct TimerView: View {
    @State private var timer = RestTimer()
    @State private var ringer = Ringer()
    @State private var hours = 0
    @State private var minutes = 1
    @State private var seconds = 30
    @State private var showCustom = false
    // shortcut: recents stored as comma-separated seconds, move to SwiftData if they need syncing.
    @AppStorage("recentTimers") private var recentsRaw = ""

    private var recents: [Int] { recentsRaw.split(separator: ",").compactMap { Int($0) } }
    private var pickedSeconds: Int { hours * 3600 + minutes * 60 + seconds }

    var body: some View {
        content
            .task(id: timer.endDate) {
                guard let end = timer.endDate else { return }
                try? await Task.sleep(for: .seconds(end.timeIntervalSinceNow))
                // Ringing is done by the system alarm (Ringer); just reset the UI.
                if !Task.isCancelled, timer.endDate == end { timer.cancel() }
            }
    }

    // MARK: - Watch

    #if os(watchOS)
    private let presets = [60, 180, 300, 600, 900, 1800, 3600, 7200]

    @ViewBuilder private var content: some View {
        if timer.isIdle {
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(spacing: 6), count: 3), spacing: 6) {
                    ForEach(presets, id: \.self) { s in
                        Button { start(s) } label: { presetLabel(s) }
                            .buttonStyle(.plain)
                    }
                    Button { showCustom = true } label: {
                        circle { Text("Autre").font(.system(size: 15, weight: .semibold)) }
                    }
                    .buttonStyle(.plain)
                }
                if !recents.isEmpty {
                    Text("Récents").font(.headline).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 8)
                    ForEach(recents, id: \.self) { s in
                        Button { start(s) } label: {
                            HStack {
                                Text(format(TimeInterval(s))).font(.title3.monospacedDigit())
                                Spacer()
                                Image(systemName: "play.fill").foregroundStyle(.orange)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Minuteurs")
            .sheet(isPresented: $showCustom) { watchPicker }
        } else {
            VStack(spacing: 8) {
                ring(lineWidth: 7, font: .system(size: 34, weight: .medium))
                HStack {
                    roundButton("xmark", background: .gray.opacity(0.3), foreground: .white, action: cancel)
                    Spacer()
                    roundButton(timer.isPaused ? "play.fill" : "pause.fill",
                                background: .orange.opacity(0.3), foreground: .orange, action: togglePause)
                }
            }
            .padding(.horizontal, 4)
        }
    }

    private func presetLabel(_ s: Int) -> some View {
        circle {
            VStack(spacing: -2) {
                Text("\(s >= 3600 ? s / 3600 : s / 60)").font(.system(size: 22, weight: .semibold))
                Text(s >= 3600 ? "H" : "MIN").font(.system(size: 10, weight: .semibold)).foregroundStyle(.secondary)
            }
        }
    }

    private func circle<Label: View>(@ViewBuilder _ label: () -> Label) -> some View {
        label()
            .frame(maxWidth: .infinity)
            .aspectRatio(1, contentMode: .fit)
            .background(Circle().fill(.gray.opacity(0.25)))
    }

    private var watchPicker: some View {
        VStack {
            HStack(spacing: 2) {
                wheel("h", $hours, 0..<24)
                wheel("min", $minutes, 0..<60)
                wheel("s", $seconds, 0..<60)
            }
            Button("Démarrer") {
                showCustom = false
                start(pickedSeconds)
            }
            .tint(.green)
            .disabled(pickedSeconds == 0)
        }
    }

    // MARK: - iPhone

    #else
    @ViewBuilder private var content: some View {
        VStack(spacing: 0) {
            Group {
                if timer.isIdle {
                    HStack(spacing: 0) {
                        wheel("heures", $hours, 0..<24)
                        wheel("min", $minutes, 0..<60)
                        wheel("s", $seconds, 0..<60)
                    }
                    .padding(.horizontal)
                } else {
                    VStack(spacing: 0) {
                        ring(lineWidth: 8, font: .system(size: 80, weight: .thin))
                        if let end = timer.endDate {
                            Label(end.formatted(date: .omitted, time: .shortened), systemImage: "bell.fill")
                                .font(.headline).foregroundStyle(.secondary)
                                .padding(.top, -90)
                        }
                    }
                    .padding(.horizontal, 30)
                }
            }
            .frame(height: 360)

            HStack {
                roundButton("Annuler", background: .gray.opacity(0.25), foreground: timer.isIdle ? .gray : .white, action: cancel)
                    .disabled(timer.isIdle)
                Spacer()
                if timer.isIdle {
                    roundButton("Démarrer", background: .green.opacity(0.25), foreground: .green) { start(pickedSeconds) }
                        .disabled(pickedSeconds == 0)
                } else if timer.isPaused {
                    roundButton("Reprendre", background: .green.opacity(0.25), foreground: .green, action: togglePause)
                } else {
                    roundButton("Pause", background: .orange.opacity(0.25), foreground: .orange, action: togglePause)
                }
            }
            .padding(.horizontal)

            List {
                if !recents.isEmpty {
                    Section("Récents") {
                        ForEach(recents, id: \.self) { s in
                            HStack {
                                Text(format(TimeInterval(s))).font(.system(size: 44, weight: .light).monospacedDigit())
                                Spacer()
                                Button { start(s) } label: {
                                    Image(systemName: "play.fill").foregroundStyle(.green)
                                        .frame(width: 44, height: 44).background(Circle().fill(.green.opacity(0.25)))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .listStyle(.plain)
        }
        .navigationTitle("Minuteurs")
        .navigationBarTitleDisplayMode(.inline)
    }
    #endif

    // MARK: - Shared pieces

    private func wheel(_ unit: String, _ value: Binding<Int>, _ range: Range<Int>) -> some View {
        HStack(spacing: 2) {
            Picker(unit, selection: value) {
                ForEach(range, id: \.self) { Text("\($0)").monospacedDigit() }
            }
            .pickerStyle(.wheel)
            .labelsHidden()
            Text(unit).font(.caption.weight(.semibold))
        }
    }

    private func ring(lineWidth: CGFloat, font: Font) -> some View {
        TimelineView(.animation(paused: timer.isPaused)) { context in
            let left = timer.remaining(at: context.date)
            ZStack {
                Circle().stroke(.gray.opacity(0.3), lineWidth: lineWidth)
                Circle()
                    .trim(from: 0, to: timer.duration > 0 ? left / timer.duration : 0)
                    .stroke(.orange, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text(format(left.rounded(.up)))
                    .font(font.monospacedDigit())
                    .minimumScaleFactor(0.5)
                    .padding(lineWidth * 2)
            }
            .aspectRatio(1, contentMode: .fit)
        }
    }

    /// Apple's round control: either an SF Symbol name or a text label.
    private func roundButton(_ title: String, background: Color, foreground: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Group {
                if title.contains(".") || title == "xmark" {
                    Image(systemName: title).font(.title3.weight(.semibold))
                } else {
                    Text(title).font(.subheadline)
                }
            }
            .foregroundStyle(foreground)
            .frame(width: diameter, height: diameter)
            .background(Circle().fill(background))
            .overlay(Circle().inset(by: -4).stroke(background, lineWidth: 2))
        }
        .buttonStyle(.plain)
    }

    #if os(watchOS)
    private let diameter: CGFloat = 46
    #else
    private let diameter: CGFloat = 84
    #endif

    // MARK: - Actions

    private func start(_ seconds: Int) {
        timer.start(TimeInterval(seconds))
        recentsRaw = ([seconds] + recents.filter { $0 != seconds }).prefix(5).map(String.init).joined(separator: ",")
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
        Duration.seconds(t).formatted(.time(pattern: t >= 3600 ? .hourMinuteSecond : .minuteSecond))
    }
}
