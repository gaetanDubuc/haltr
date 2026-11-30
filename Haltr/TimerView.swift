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
        container
            .task(id: timer.endDate) {
                guard let end = timer.endDate else { return }
                try? await Task.sleep(for: .seconds(end.timeIntervalSinceNow))
                // Ringing is done by the system alarm (Ringer); just reset the UI.
                guard !Task.isCancelled, timer.endDate == end else { return }
                #if os(watchOS)
                finished = timer.duration
                #endif
                timer.cancel()
            }
    }

    // MARK: - Watch

    #if os(watchOS)
    // shortcut: pins stored as comma-separated seconds, defaults to the user's own Clock pins.
    @AppStorage("pinnedTimers") private var pinnedRaw = "90,75,45"
    @State private var pinTarget: Int?
    @State private var isEditing = false

    private var pinned: [Int] { pinnedRaw.split(separator: ",").compactMap { Int($0) } }

    @State private var showRunning = false
    @State private var finished: TimeInterval?
    @Environment(\.scenePhase) private var scenePhase

    // Own stack so the end-of-timer task and the Terminé page outlive the pushed running page.
    private var container: some View {
        NavigationStack { content }
        .fullScreenCover(isPresented: Binding(get: { finished != nil }, set: { if !$0 { dismissFinished() } })) {
            finishedPage
        }
        #if DEBUG
        // `-demoTimer N` starts an N-second timer at launch, to check the flow on the simulator without taps.
        .onAppear {
            let n = UserDefaults.standard.integer(forKey: "demoTimer")
            if n > 0, timer.isIdle, finished == nil { start(n) }
        }
        #endif
        .onChange(of: scenePhase) { old, new in
            // Wrist flick / crown sends the app home (.background): stop like the Clock app.
            // Lowering the arm only makes it .inactive, and the alarm keeps ringing.
            if new == .background, finished != nil { dismissFinished() }
        }
    }

    // Like the Clock app: tapping a timer always opens its own page; going back keeps it running.
    private var content: some View {
        ScrollView {
            if !timer.isIdle {
                Button { showRunning = true } label: {
                    HStack {
                        Image(systemName: "timer").foregroundStyle(Color.timerOrange)
                        TimelineView(.periodic(from: .now, by: 1)) { context in
                            Text(format(timer.remaining(at: context.date).rounded(.up))).monospacedDigit()
                        }
                    }
                }
                .padding(.bottom, 6)
            }
            let others = recents.filter { !pinned.contains($0) }
            if !pinned.isEmpty { section("Épinglé(s)", pinned, withAdd: others.isEmpty) }
            if !others.isEmpty || pinned.isEmpty { section("Récents", others, withAdd: true) }
            Button(isEditing ? "OK" : "Modifier") { isEditing.toggle() }
                .buttonBorderShape(.capsule)
                .controlSize(.small)

        }
        .navigationTitle("Minuteurs")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(isPresented: $showRunning) { runningPage }
        .sheet(isPresented: $showCustom) { watchPicker }
        .confirmationDialog("", isPresented: Binding(get: { pinTarget != nil }, set: { if !$0 { pinTarget = nil } })) {
            if let s = pinTarget {
                Button(pinned.contains(s) ? "Désépingler" : "Épingler") { togglePin(s) }
            }
        }
        .onChange(of: timer.isIdle) { _, idle in if idle { showRunning = false } }
    }

    /// Clock-app "Terminé" screen: full orange, dark ring, ✕ to stop, ↻ to restart.
    private var finishedPage: some View {
        ZStack {
            Color(.displayP3, red: 240/255, green: 152/255, blue: 71/255)
            Circle().strokeBorder(Color(.displayP3, red: 194/255, green: 104/255, blue: 39/255), lineWidth: 5)
                .padding(.horizontal, 15)
            VStack(spacing: 0) {
                Text("Minuteur").font(.system(size: 19, weight: .semibold)).offset(y: 1)
                Text("Terminé").font(.system(size: 44, weight: .regular)).minimumScaleFactor(0.6)
                Text(clockDuration(Int(finished ?? 0))).font(.system(size: 19, weight: .semibold))
                    .padding(.top, 1)
            }
            .foregroundStyle(.black)
            // Measured on the Clock app: 34 pt buttons, 15.5 pt from the side and 18.5 pt from the bottom edge.
            VStack {
                Spacer()
                HStack {
                    // Double tap stops and goes back to the timers list; the wrist flick is system-only (always goes home).
                    finishedButton("xmark") { dismissFinished() }
                        .handGestureShortcut(.primaryAction)
                    Spacer()
                    finishedButton("arrow.counterclockwise") {
                        let again = Int(finished ?? 0)
                        dismissFinished()
                        start(again)
                    }
                }
                .padding(.horizontal, 15.5)
                .padding(.bottom, 18.5)
            }
        }
        .ignoresSafeArea() // whole page is laid out on the full screen, centred on the ring
        .contentShape(Rectangle())
        .onTapGesture(count: 2) { dismissFinished() } // double tap anywhere stops the alarm
        .toolbar(.hidden, for: .navigationBar)
    }

    private func finishedButton(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 19.5, weight: .semibold)).foregroundStyle(Color(.displayP3, red: 49/255, green: 0/255, blue: 0/255))
                .frame(width: 34, height: 34)
                .background(Circle().fill(Color(.displayP3, red: 246/255, green: 197/255, blue: 116/255)))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(symbol == "xmark" ? "Arrêter" : "Répéter")
        .accessibilityIdentifier(symbol)
    }

    /// "1 s", "1 min 30 s", "1 h 5 min" — the Clock app's wording (the system formatter says "1 sec").
    private func clockDuration(_ s: Int) -> String {
        [(s / 3600, "h"), (s % 3600 / 60, "min"), (s % 60, "s")]
            .filter { $0.0 > 0 }
            .map { "\($0.0) \($0.1)" }
            .joined(separator: " ")
    }

    private func dismissFinished() {
        finished = nil
        ringer.cancel() // stops the alarm haptics
    }

    private var runningPage: some View {
        VStack(spacing: 8) {
            // Tap the timer: pause / resume. Double tap (screen or pinch gesture): reset.
            ring(lineWidth: 7, font: .system(size: 34, weight: .medium))
                .contentShape(Circle())
                .onTapGesture(count: 2) { cancel() }
                .onTapGesture { togglePause() }
                .accessibilityAddTraits(.isButton)
                .accessibilityHint("Toucher pour mettre en pause, toucher deux fois pour réinitialiser")
            HStack {
                roundButton("xmark", background: .gray.opacity(0.3), foreground: .white, action: cancel)
                    .handGestureShortcut(.primaryAction, isEnabled: finished == nil) // Terminé owns the pinch when shown
                Spacer()
                roundButton(timer.isPaused ? "play.fill" : "pause.fill",
                            background: Color.timerOrange.opacity(0.3), foreground: Color.timerOrange, action: togglePause)
            }
        }
        .padding(.horizontal, 4)
    }

    private func section(_ title: String, _ items: [Int], withAdd: Bool) -> some View {
        VStack(alignment: .leading, spacing: 12.5) {
            Text(title).font(.system(size: 16.5, weight: .semibold)).padding(.leading, -1)
            LazyVGrid(columns: [GridItem(spacing: 7.5), GridItem()], spacing: 10) {
                ForEach(items, id: \.self) { s in
                    tile(s)
                        .overlay(alignment: .topLeading) {
                            if isEditing { Image(systemName: "minus.circle.fill").font(.title3).foregroundStyle(.white, .red) }
                        }
                        .onTapGesture { isEditing ? remove(s) : start(s) }
                        .onLongPressGesture { pinTarget = s }
                        .accessibilityElement(children: .combine)
                        .accessibilityAddTraits(.isButton)
                        .accessibilityIdentifier("tile-\(s)")
                }
                if withAdd {
                    disc(rim: false) { Image(systemName: "plus").font(.system(size: 34, weight: .medium)) }
                        .onTapGesture { showCustom = true }
                        .accessibilityElement()
                        .accessibilityLabel("Nouveau minuteur")
                        .accessibilityAddTraits(.isButton)
                        .accessibilityIdentifier("add")
                }
            }
        }
        .padding(.leading, 14)
        .padding(.trailing, 15)
        .padding(.bottom, 8)
    }

    /// Clock-app tile: dark disc, orange rim, "1:30" + orange unit.
    private func tile(_ s: Int) -> some View {
        let (value, unit): (String, String) =
            s < 60 ? ("\(s)", "S")
            : s < 3600 ? (s % 60 == 0 ? "\(s / 60)" : "\(s / 60):\(String(format: "%02d", s % 60))", "MIN")
            : (s % 3600 == 0 ? "\(s / 3600)" : "\(s / 3600):\(String(format: "%02d", s % 3600 / 60))", "H")
        return disc(rim: true) {
            VStack(spacing: -3) {
                Text(value).font(.system(size: 30, weight: .medium)).minimumScaleFactor(0.6)
                Text(unit).font(.system(size: 13, weight: .bold)).tracking(0.8).foregroundStyle(Color.timerOrange)
            }
        }
    }

    /// The circle fills the column width; content is laid over it so it can't shrink the disc.
    private func disc<Label: View>(rim: Bool, @ViewBuilder _ label: () -> Label) -> some View {
        // Gray disc with the orange ring inset 2 pt, as measured on the Clock app.
        Circle().fill(Color(.displayP3, red: 44/255, green: 42/255, blue: 45/255))
            .overlay { if rim { Circle().strokeBorder(Color.timerOrange, lineWidth: 2.5).padding(2) } }
            .overlay { label() }
            .aspectRatio(1, contentMode: .fit)
            .contentShape(Circle())
    }

    private func remove(_ s: Int) {
        pinnedRaw = pinned.filter { $0 != s }.map(String.init).joined(separator: ",")
        recentsRaw = recents.filter { $0 != s }.map(String.init).joined(separator: ",")
    }

    private func togglePin(_ s: Int) {
        let list = pinned.contains(s) ? pinned.filter { $0 != s } : pinned + [s]
        pinnedRaw = list.map(String.init).joined(separator: ",")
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
    // Already wrapped in a NavigationStack by the app.
    private var container: some View { content }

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
                    .stroke(Color.timerOrange, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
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
        .accessibilityIdentifier(title)
    }

    #if os(watchOS)
    private let diameter: CGFloat = 46
    #else
    private let diameter: CGFloat = 84
    #endif

    // MARK: - Actions

    private func start(_ seconds: Int) {
        timer.start(TimeInterval(seconds))
        #if os(watchOS)
        showRunning = true
        #endif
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

extension Color {
    /// Clock app timer orange. Colours are in P3, calibrated against on-device screenshots of the Clock app.
    static let timerOrange = Color(.displayP3, red: 236/255, green: 154/255, blue: 80/255)
}
