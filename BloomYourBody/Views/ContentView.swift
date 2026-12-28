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
                    HStack {
                        VStack(alignment: .leading) {
                            Text("Nivel \(store.level)")
                                .font(.title2.bold())
                            Text("\(store.xpInCurrentLevel) / 100 XP")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text("\(store.totalXP) XP total")
                            .font(.headline)
                            .foregroundStyle(.purple)
                    }
                    .padding(.vertical, 4)
                    
                    ProgressView(value: Double(store.xpInCurrentLevel), total: 100)
                        .tint(.purple)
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
