import SwiftUI
import SwiftData

@main
struct HaltrApp: App {
    var body: some Scene {
        WindowGroup {
            TabView {
                TimerView()
                ExercisesView()
            }
            .tabViewStyle(.verticalPage)
        }
        .modelContainer(for: Exercise.self)
    }
}
