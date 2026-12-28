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
    @EnvironmentObject var heroStore: HeroStore
    @EnvironmentObject var notifications: MiniNotificationStore

    private var spellStatus: String {
        guard let campaign = SpellCampaign.bundled else { return "Lectura no disponible" }
        let state = store.spell
        if state.victories.count == campaign.pages.count { return "Colección completada · Lectura libre" }
        if state.lastVictory >= store.spellDay { return "Reino a salvo · Vuelve otro día" }
        if state.postponed == store.spellDay { return "Pospuesto · Retomar cuando quieras" }
        if state.offset > 0 || state.failed { return "Continuar con Mini" }
        return "Mini · ¡Defiende Oz! · Página \(state.victories.count + 1) de \(campaign.pages.count)"
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(alignment: .center, spacing: 16) {
                        HeroSpriteView(hero: heroStore.hero, level: store.level, showBrooch: true)
                            .frame(width: 96, height: 128)
                        VStack(alignment: .leading, spacing: 6) {
                            Text(heroStore.hero.name)
                                .font(.title2.bold())
                            Text("Nivel \(store.level) · \(BloomStage(level: store.level).rawValue)")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.purple)
                            ProgressView(value: Double(store.xpInCurrentLevel), total: 100)
                                .tint(.purple)
                            Text("\(store.xpInCurrentLevel) / 100 XP")
                                .font(.subheadline.monospacedDigit())
                            Text("\(store.totalXP) XP en total")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 6)

                    Text("Mini: Cada hábito hace crecer tu broche de flor.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Section("Aventura") {
                    NavigationLink {
                        LibraryView()
                    } label: {
                        Label("Biblioteca", systemImage: "books.vertical.fill")
                    }
                    NavigationLink {
                        ReadingSpellView()
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Label("Hechizo de lectura", systemImage: "wand.and.stars")
                            Text(spellStatus).font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                    Toggle("Avisos de Mini", isOn: Binding(
                        get: { notifications.enabled },
                        set: { notifications.setEnabled($0) }
                    ))
                }

                ForEach(Mission.Category.allCases, id: \.self) { category in
                    Section(category.rawValue) {
                        ForEach(store.missions.filter { $0.category == category }) { mission in
                            MissionRow(mission: mission)
                        }
                        NavigationLink {
                            MiniReadingList(category: category)
                        } label: {
                            Label("Leer con Mini · \(category.rawValue)", systemImage: "text.book.closed")
                                .font(.subheadline).foregroundStyle(.purple)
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
            .onAppear { notifications.refresh() }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
                store.checkAndResetIfNewDay()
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
        .environmentObject(HeroStore())
        .environmentObject(MiniNotificationStore())
}
