import SwiftUI

extension Mission.Category {
    var color: Color {
        switch self {
        case .salud: return .green
        case .higiene: return .blue
        case .tareas: return .orange
        }
    }
    
    var icon: String {
        switch self {
        case .salud: return "heart.fill"
        case .higiene: return "drop.fill"
        case .tareas: return "checklist"
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var store: MissionStore
    
    var body: some View {
        NavigationStack {
            List {
                Section {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 16) {
                            BloomAvatar(level: store.level)
                            levelDetails.frame(minWidth: 125)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        VStack(spacing: 12) {
                            BloomAvatar(level: store.level)
                            levelDetails
                        }
                    }
                    .padding(.vertical, 6)
                }

                ForEach(Mission.Category.allCases, id: \.self) { category in
                    Section(category.rawValue) {
                        ForEach(store.missions.filter { $0.category == category }) { mission in
                            MissionRow(mission: mission)
                        }
                    }
                }
            }
            .navigationTitle("Bloom Your Body")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Text("Hoy")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var levelDetails: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Nivel \(store.level)")
                .font(.title2.bold())
                .contentTransition(.numericText())
            Text(BloomStage(level: store.level).rawValue)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.purple)
            ProgressView(value: Double(store.xpInCurrentLevel), total: 100)
                .tint(.purple)
                .accessibilityLabel("Progreso al nivel \(store.level + 1)")
            Text("\(store.xpInCurrentLevel) / 100 XP")
                .font(.subheadline.monospacedDigit())
            Text("\(store.totalXP) XP en total")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

struct MissionRow: View {
    let mission: Mission
    @EnvironmentObject var store: MissionStore
    
    var body: some View {
        HStack {
            Image(systemName: mission.isCompleted ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(mission.isCompleted ? Color.green : Color.secondary)
                .font(.title3)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(mission.title)
                    .strikethrough(mission.isCompleted)
                    .foregroundStyle(mission.isCompleted ? .secondary : .primary)
            }
            
            Spacer()
            
            Text("+10 XP")
                .font(.caption)
                .foregroundStyle(mission.category.color)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            store.toggleMission(mission)
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(MissionStore())
}
