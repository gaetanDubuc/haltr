import Foundation
import SwiftData

@Model
final class Exercise {
    var name: String
    var createdAt: Date
    @Relationship(deleteRule: .cascade, inverse: \WorkSet.exercise)
    var sets: [WorkSet] = []

    init(name: String) {
        self.name = name
        self.createdAt = .now
    }
}

@Model
final class WorkSet {
    var weight: Double
    var reps: Int
    var date: Date
    var exercise: Exercise?

    init(weight: Double, reps: Int) {
        self.weight = weight
        self.reps = reps
        self.date = .now
    }
}
