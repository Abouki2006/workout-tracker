import SwiftUI

struct ContentView: View {
    @EnvironmentObject var store: WorkoutStore
    @State private var showingAdd = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    HStack(spacing: 12) {
                        StatCard(title: "Time", value: "\(store.weekMinutes)", subtitle: "min")
                        StatCard(title: "Sets", value: "\(store.weekSets)", subtitle: "this week")
                        StatCard(title: "Volume", value: formattedVolume, subtitle: "lb")
                    }

                    if store.weekSessions.isEmpty {
                        ContentUnavailableView(
                            "No Workouts Yet",
                            systemImage: "figure.strengthtraining.traditional",
                            description: Text("Tap + to record your first workout.")
                        )
                        .padding(.top, 50)
                    } else {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("This Week")
                                .font(.title2.bold())

                            ForEach(store.weekSessions) { session in
                                NavigationLink {
                                    WorkoutDetailView(session: session)
                                } label: {
                                    SessionRow(session: session)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Workout Tracker")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingAdd = true } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                    }
                    .accessibilityLabel("Add workout")
                }
            }
            .sheet(isPresented: $showingAdd) {
                AddWorkoutView()
            }
        }
    }

    private var formattedVolume: String {
        if store.weekVolume >= 1000 {
            return String(format: "%.1fk", store.weekVolume / 1000)
        }
        return String(format: "%.0f", store.weekVolume)
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.title2.bold())
            Text(subtitle).font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}

struct SessionRow: View {
    let session: WorkoutSession

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 5) {
                Text(session.date, format: .dateTime.weekday(.wide).month(.abbreviated).day())
                    .font(.headline)
                Text("\(session.exercises.count) exercises • \(session.durationMinutes) min")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .foregroundStyle(.tertiary)
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}

struct WorkoutDetailView: View {
    let session: WorkoutSession

    var body: some View {
        List {
            Section("Workout") {
                LabeledContent("Date", value: session.date.formatted(date: .long, time: .omitted))
                LabeledContent("Duration", value: "\(session.durationMinutes) min")
            }

            ForEach(session.exercises) { exercise in
                Section(exercise.name) {
                    ForEach(Array(exercise.sets.enumerated()), id: \.element.id) { index, set in
                        HStack {
                            Text("Set \(index + 1)")
                            Spacer()
                            Text("\(set.reps) reps")
                            Text("× \(formatWeight(set.weight)) lb")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle("Workout")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func formatWeight(_ weight: Double) -> String {
        weight.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(weight)) : String(format: "%.1f", weight)
    }
}

struct AddWorkoutView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var store: WorkoutStore

    @State private var date = Date()
    @State private var duration = 45
    @State private var exercises: [Exercise] = [Exercise(name: "Exercise 1")]

    var body: some View {
        NavigationStack {
            Form {
                Section("Workout Info") {
                    DatePicker("Date", selection: $date, displayedComponents: [.date, .hourAndMinute])
                    Stepper("Duration: \(duration) min", value: $duration, in: 1...300)
                }

                ForEach($exercises) { $exercise in
                    Section {
                        TextField("Exercise name", text: $exercise.name)

                        ForEach($exercise.sets) { set in
                            HStack {
                                Text("Set \(exercise.sets.firstIndex(where: { $0.id == set.id }).map { $0 + 1 } ?? 1)")
                                Spacer()
                                Text("\(set.reps) reps × \(formatWeight(set.weight)) lb")
                                    .foregroundStyle(.secondary)
                            }
                        }

                        Button {
                            exercise.sets.append(WorkoutSet(reps: 10, weight: 0))
                        } label: {
                            Label("Add Set", systemImage: "plus")
                        }

                        if exercises.count > 1 {
                            Button("Delete Exercise", role: .destructive) {
                                exercises.removeAll { $0.id == exercise.id }
                            }
                        }
                    } header: {
                        Text("Exercise")
                    }
                }

                Button {
                    exercises.append(Exercise(name: "Exercise \(exercises.count + 1)"))
                } label: {
                    Label("Add Exercise", systemImage: "plus.circle")
                }
            }
            .navigationTitle("New Workout")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        store.add(WorkoutSession(date: date, durationMinutes: duration, exercises: exercises))
                        dismiss()
                    }
                    .disabled(exercises.allSatisfy { $0.sets.isEmpty || $0.name.trimmingCharacters(in: .whitespaces).isEmpty })
                }
            }
        }
    }

    private func formatWeight(_ weight: Double) -> String {
        weight.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(weight)) : String(format: "%.1f", weight)
    }
}
