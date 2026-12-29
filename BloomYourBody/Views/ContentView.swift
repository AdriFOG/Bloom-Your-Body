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
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .center, spacing: 12) {
                            HeroSpriteView(hero: heroStore.hero, level: store.level, showBrooch: true)
                                .frame(width: 84, height: 112)
                            BloomAvatar(level: store.level)
                            levelDetails
                        }
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(alignment: .center, spacing: 16) {
                                HeroSpriteView(hero: heroStore.hero, level: store.level, showBrooch: true)
                                    .frame(width: 96, height: 128)
                                levelDetails
                            }
                            BloomAvatar(level: store.level)
                        }
                    }
                    .padding(.vertical, 6)

                    Text(store.welcomeBackMessage ?? "Mini: Cada hábito hace crecer tu broche de flor. El jardín florece con cada hábito conquistado.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Section("Jardín de Oz") {
                    OzGardenView(flowers: store.masteredFlowers, compact: true)
                    NavigationLink("Ver el jardín") {
                        ScrollView {
                            OzGardenView(flowers: store.masteredFlowers)
                                .padding()
                        }
                        .navigationTitle("Jardín de Oz")
                    }
                }

                Section("Aventura") {
                    NavigationLink {
                        LibraryView()
                    } label: {
                        Label("Biblioteca", systemImage: "books.vertical.fill")
                    }
                    NavigationLink {
                        MiniReadingList()
                    } label: {
                        Label("Leer con Mini", systemImage: "text.book.closed")
                    }
                    NavigationLink {
                        ReadingSpellView()
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Label("Hechizo de lectura", systemImage: "wand.and.stars")
                            Text(spellStatus).font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                    NavigationLink("Catálogo de 20 hábitos") {
                        HabitCatalogView()
                    }
                    Toggle("Avisos de Mini", isOn: Binding(
                        get: { notifications.enabled },
                        set: { notifications.setEnabled($0) }
                    ))
                }

                ForEach(HabitMoment.allCases, id: \.self) { moment in
                    let items = store.visibleHabits(moment: moment)
                    if !items.isEmpty {
                        Section(moment.title) {
                            ForEach(items) { chain in
                                HabitMissionRow(chain: chain)
                            }
                        }
                    }
                }

                let weekly = store.weeklyHabits()
                if !weekly.isEmpty {
                    Section("Esta semana") {
                        ForEach(weekly) { chain in
                            HabitMissionRow(chain: chain)
                        }
                    }
                }

                let monthly = store.monthlyHabits()
                if !monthly.isEmpty {
                    Section("Este mes") {
                        ForEach(monthly) { chain in
                            HabitMissionRow(chain: chain)
                        }
                    }
                }

                let events = store.eventHabits()
                if !events.isEmpty {
                    Section("Cuando ocurra") {
                        ForEach(events) { chain in
                            HabitMissionRow(chain: chain)
                        }
                    }
                }

                Section("Tareas") {
                    ForEach(store.missions) { mission in
                        MissionRow(mission: mission)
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
            .onAppear {
                notifications.refresh()
                store.checkAndResetIfNewDay()
            }
        }
    }

    private var levelDetails: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(heroStore.hero.name)
                .font(.title2.bold())
            Text("Nivel \(store.level)")
                .font(.title3.bold())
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
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct HabitMissionRow: View {
    let chain: HabitChain
    @EnvironmentObject var store: MissionStore

    var body: some View {
        let step = store.currentStep(for: chain)
        let done = store.isHabitCompletedNow(chain.id)
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                Button {
                    if done {
                        store.uncompleteHabit(chain.id)
                    } else {
                        store.completeHabit(chain.id, minimum: false)
                    }
                } label: {
                    Image(systemName: done ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(done ? Color.green : Color.secondary)
                        .font(.title3)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(done ? "Desmarcar \(chain.title)" : "Marcar \(chain.title)")

                VStack(alignment: .leading, spacing: 3) {
                    NavigationLink {
                        HabitDetailView(chainID: chain.id)
                    } label: {
                        Text(chain.title)
                            .font(.headline)
                            .strikethrough(done)
                    }
                    Text(step.title)
                        .font(.subheadline)
                        .foregroundStyle(done ? .secondary : .primary)
                    Text("Después de… \(store.cue(for: chain))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("\(step.cadence.title) · \(store.cadenceStatus(for: chain)) · \(store.durationLabel(for: step))")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Text("+10 XP")
                    .font(.caption)
                    .foregroundStyle(pillarColor(chain.pillar))
            }

            if !done {
                Button("Versión mínima") {
                    store.completeHabit(chain.id, minimum: true)
                }
                .font(.caption)
                .buttonStyle(.bordered)
            }

            if store.invitation(for: chain.id) != nil {
                Text("Mini te invita a evolucionar este hábito cuando quieras.")
                    .font(.caption)
                    .foregroundStyle(.purple)
            }
        }
        .padding(.vertical, 4)
    }

    private func pillarColor(_ pillar: HabitPillar) -> Color {
        switch pillar {
        case .salud: return .green
        case .higiene: return .blue
        case .autoestima: return .pink
        case .economia: return .orange
        case .psicologia: return .purple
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
