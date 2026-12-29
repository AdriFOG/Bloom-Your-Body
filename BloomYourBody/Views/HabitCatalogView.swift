import SwiftUI

struct HabitCatalogView: View {
    @EnvironmentObject var store: MissionStore

    var body: some View {
        List {
            Section {
                Text("Mini: Hay 20 cadenas. Puedes activar, pausar o cambiar hábitos cuando quieras. Pausar no quita experiencia ni flores.")
                    .font(.subheadline)
                Text("Activos: \(store.activeHabits.count) de \(HabitCatalog.maxActive)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                NavigationLink("Hablar con Mini otra vez") {
                    HabitOnboardingView(reopening: true, embedsNavigation: false)
                }
            }

            ForEach(HabitPillar.allCases) { pillar in
                Section(pillar.title) {
                    Text(pillar.ally)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    ForEach(store.catalog.filter { $0.pillar == pillar }) { chain in
                        CatalogRow(chain: chain)
                    }
                }
            }
        }
        .navigationTitle("Catálogo de hábitos")
    }
}

private struct CatalogRow: View {
    let chain: HabitChain
    @EnvironmentObject var store: MissionStore

    var body: some View {
        let progress = store.progress(for: chain.id)
        let active = progress?.isActive == true
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(chain.title)
                        .font(.headline)
                    Text(chain.step(for: progress?.currentStage ?? .facil).title)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(chain.step(for: progress?.currentStage ?? .facil).cadence.title)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                NavigationLink("Ver") {
                    HabitDetailView(chainID: chain.id)
                }
                .font(.caption)
            }
            HStack {
                if active {
                    Button("Pausar") {
                        _ = store.setActive(chain.id, active: false)
                    }
                } else {
                    Button("Activar") {
                        _ = store.setActive(chain.id, active: true)
                    }
                    .disabled(store.activeHabits.count >= HabitCatalog.maxActive)
                }
            }
            .buttonStyle(.bordered)
        }
        .padding(.vertical, 4)
    }
}
