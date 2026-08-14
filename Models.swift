import Foundation

struct WorkoutSet: Identifiable, Codable {
    var id = UUID()
    var reps: Int
    var weight: Double
}

struct Exercise: Identifiable, Codable {
    var id = UUID()
    var name: String
    var sets: [WorkoutSet] = []
}

struct WorkoutSession: Identifiable, Codable {
    var id = UUID()
    var date: Date
    var durationMinutes: Int
    var exercises: [Exercise]
}

final class WorkoutStore: ObservableObject {
    @Published var sessions: [WorkoutSession] = [] {
        didSet { save() }
    }

    private let key = "WorkoutTracker.sessions"

    init() {
        load()
    }

    var weekSessions: [WorkoutSession] {
        let calendar = Calendar.current
        guard let interval = calendar.dateInterval(of: .weekOfYear, for: Date()) else { return [] }
        return sessions.filter { interval.contains($0.date) }.sorted { $0.date > $1.date }
    }

    var weekMinutes: Int { weekSessions.reduce(0) { $0 + $1.durationMinutes } }
    var weekSets: Int {
        weekSessions.reduce(0) { total, session in
            total + session.exercises.reduce(0) { $0 + $1.sets.count }
        }
    }
    var weekVolume: Double {
        weekSessions.reduce(0) { total, session in
            total + session.exercises.reduce(0) { exTotal, exercise in
                exTotal + exercise.sets.reduce(0) { $0 + Double($1.reps) * $1.weight }
            }
        }
    }

    func add(_ session: WorkoutSession) {
        sessions.append(session)
    }

    func delete(_ session: WorkoutSession) {
        sessions.removeAll { $0.id == session.id }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(sessions) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: key),
              let decoded = try? JSONDecoder().decode([WorkoutSession].self, from: data) else { return }
        sessions = decoded
    }
}
