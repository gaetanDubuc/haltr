import SwiftUI
import SwiftData

struct ExercisesView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Exercise.createdAt) private var exercises: [Exercise]
    @State private var newName = ""

    var body: some View {
        NavigationStack {
            List {
                ForEach(exercises) { exercise in
                    NavigationLink(exercise.name) { ExerciseDetailView(exercise: exercise) }
                }
                .onDelete { offsets in
                    offsets.forEach { context.delete(exercises[$0]) }
                }
                TextField("Nouvel exercice", text: $newName)
                    .onSubmit(add)
            }
            .navigationTitle("Exercices")
        }
    }

    private func add() {
        let name = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        context.insert(Exercise(name: name))
        newName = ""
    }
}

struct ExerciseDetailView: View {
    @Environment(\.modelContext) private var context
    let exercise: Exercise
    @State private var weight = 20.0
    @State private var reps = 10

    private var days: [(day: Date, sets: [WorkSet])] {
        Dictionary(grouping: exercise.sets ?? []) { Calendar.current.startOfDay(for: $0.date) }
            .map { ($0.key, $0.value.sorted { $0.date < $1.date }) }
            .sorted { $0.day > $1.day }
    }

    var body: some View {
        List {
            Section {
                // First so the next set (pre-filled from the last one) is one tap, no scrolling on the Watch.
                Button("Ajouter la série", action: addSet)
                    .tint(.orange)
                Stepper(value: $weight, in: 0...500, step: 2.5) {
                    Text("\(weight.formatted()) kg")
                }
                Stepper(value: $reps, in: 1...100) {
                    Text("\(reps) reps")
                }
            }
            ForEach(days, id: \.day) { day in
                Section(day.day.formatted(date: .abbreviated, time: .omitted)) {
                    ForEach(Array(day.sets.enumerated()), id: \.element.id) { index, set in
                        HStack {
                            Text("Série \(index + 1)").foregroundStyle(.secondary)
                            Spacer()
                            Text("\(set.weight.formatted()) kg × \(set.reps)")
                        }
                        .swipeActions { Button("Supprimer", role: .destructive) { context.delete(set) } }
                    }
                }
            }
        }
        .navigationTitle(exercise.name)
        .onAppear {
            // Pre-fill with the last set so logging the next one is one tap.
            if let last = exercise.sets?.max(by: { $0.date < $1.date }) {
                weight = last.weight
                reps = last.reps
            }
        }
    }

    private func addSet() {
        let set = WorkSet(weight: weight, reps: reps)
        set.exercise = exercise
        context.insert(set)
    }
}
