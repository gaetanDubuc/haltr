import Foundation
import SwiftData

@Model
final class Exercise {
    var name: String = ""
    var createdAt: Date = Date.now
    @Relationship(deleteRule: .cascade, inverse: \WorkSet.exercise)
    var sets: [WorkSet]? = []

    init(name: String) {
        self.name = name
        self.createdAt = .now
    }
}

@Model
final class WorkSet {
    var weight: Double = 0
    var reps: Int = 0
    var date: Date = Date.now
    var exercise: Exercise?

    init(weight: Double, reps: Int) {
        self.weight = weight
        self.reps = reps
        self.date = .now
    }
}
