import SwiftUI
import SwiftData

@main
struct HaltrApp: App {
    #if DEBUG
    init() {
        // UI tests: `-resetDefaults YES` starts from the default pinned timers and no recents.
        if UserDefaults.standard.bool(forKey: "resetDefaults"), let id = Bundle.main.bundleIdentifier {
            UserDefaults.standard.removePersistentDomain(forName: id)
        }
    }
    #endif

    var body: some Scene {
        WindowGroup {
            #if os(watchOS)
            TabView {
                TimerView()
                ExercisesView()
            }
            .tabViewStyle(.verticalPage)
            #else
            TabView {
                Tab("Minuteur", systemImage: "timer") { NavigationStack { TimerView() } }
                Tab("Exercices", systemImage: "dumbbell") { ExercisesView() }
            }
            .tint(.orange)
            #endif
        }
        // Store syncs between iPhone and Watch through the iCloud container in the entitlements.
        .modelContainer(for: Exercise.self)
    }
}
