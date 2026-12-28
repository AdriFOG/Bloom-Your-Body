import SwiftUI

struct HabitOnboardingView: View {
    @EnvironmentObject var store: MissionStore
    @State private var selected: Set<String> = Set(HabitCatalog.defaultActiveIDs)
    @State private var pillar: HabitPillar = .salud

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Mini: Elige hasta tres hábitos fáciles para empezar. Puedes cambiarlos cuando quieras, sin perder nada.")
                        .font(.subheadline)
                }

                Section("¿Qué área quieres cuidar primero?") {
                    Picker("Área", selection: $pillar) {
                        ForEach(HabitPillar.allCases) { item in
                            Text(item.title).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)
                    Text(pillar.ally)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("Hábitos fáciles de \(pillar.title)") {
                    ForEach(store.catalog.filter { $0.pillar == pillar }) { chain in
                        Button {
                            toggle(chain.id)
                        } label: {
                            HStack {
                                Image(systemName: selected.contains(chain.id) ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(selected.contains(chain.id) ? Color.green : Color.secondary)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(chain.title)
                                        .foregroundStyle(.primary)
                                    Text(chain.step(for: .facil).title)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }

                Section {
                    Text("Seleccionados: \(selected.count) de 3")
                        .font(.subheadline)
                    Button("Empezar con estos hábitos") {
                        store.completeOnboarding(selectedIDs: Array(selected))
                    }
                    .disabled(selected.isEmpty)
                }
            }
            .navigationTitle("Tus primeros hábitos")
        }
    }

    private func toggle(_ id: String) {
        if selected.contains(id) {
            selected.remove(id)
        } else if selected.count < 3 {
            selected.insert(id)
        }
    }
}
