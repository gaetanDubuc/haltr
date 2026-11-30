import SwiftUI
import SwiftData

@main
struct HaltrApp: App {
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
                Tab("Exercices", systemImage: "dumbbell") { ExercisesView() }
                Tab("Minuteur", systemImage: "timer") { NavigationStack { TimerView() } }
            }
            #endif
        }
        // Store syncs between iPhone and Watch through the iCloud container in the entitlements.
        .modelContainer(for: Exercise.self)
    }
}
