import SwiftUI
import SwiftData

@main
struct HaltrApp: App {
    var body: some Scene {
        WindowGroup {
            #if os(watchOS)
            TabView {
                NavigationStack { TimerView() }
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
