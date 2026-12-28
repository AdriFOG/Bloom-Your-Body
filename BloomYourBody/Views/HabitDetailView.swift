import SwiftUI

struct HabitDetailView: View {
    let chainID: String
    @EnvironmentObject var store: MissionStore
    @State private var cueDraft = ""

    var body: some View {
        if let chain = HabitCatalog.chain(id: chainID), let progress = store.progress(for: chainID) {
            List {
                Section {
                    Text(chain.title)
                        .font(.title2.bold())
                    Text(chain.pillar.ally)
                        .font(.subheadline)
                    Text(chain.benefit)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Section("Camino") {
                    ForEach(HabitStage.allCases, id: \.self) { stage in
                        let step = chain.step(for: stage)
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(stage.title)
                                    .font(.headline)
                                if progress.currentStage == stage {
                                    Text("Actual")
                                        .font(.caption)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.green.opacity(0.2))
                                }
                                if progress.highestStage >= stage && progress.currentStage != stage {
                                    Text("Alcanzada")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Text(step.title)
                            Text(step.bridge)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text("\(step.cadence.title) · \(store.durationLabel(for: step))")
                                .font(.caption2)
                            Text("Días o periodos acumulados: \(store.accumulatedCount(for: chainID, stage: stage))")
                                .font(.caption2)
                        }
                        .padding(.vertical, 4)
                    }
                }

                if let invitation = store.invitation(for: chainID) {
                    Section("Invitación de Mini") {
                        Text(invitation)
                        Button("Probar siguiente paso") {
                            store.acceptEvolution(chainID)
                        }
                        Button("Seguir como estoy") {
                            store.postponeEvolution(chainID)
                        }
                    }
                }

                Section("Señal") {
                    Text("Después de… \(store.cue(for: chain))")
                    ForEach(chain.cueOptions, id: \.self) { option in
                        Button(option) {
                            store.updateCue(chainID, cue: option)
                            cueDraft = option
                        }
                    }
                    TextField("O escribe tu propia señal", text: $cueDraft)
                        .onSubmit {
                            let trimmed = cueDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                            if !trimmed.isEmpty { store.updateCue(chainID, cue: trimmed) }
                        }
                }

                if store.currentStep(for: chain).cadence == .semanal {
                    Section("Día de revisión semanal") {
                        Picker("Día", selection: Binding(
                            get: { progress.preferredWeekday ?? 2 },
                            set: { store.updatePreferredWeekday(chainID, weekday: $0) }
                        )) {
                            Text("Domingo").tag(1)
                            Text("Lunes").tag(2)
                            Text("Martes").tag(3)
                            Text("Miércoles").tag(4)
                            Text("Jueves").tag(5)
                            Text("Viernes").tag(6)
                            Text("Sábado").tag(7)
                        }
                    }
                }

                Section("Cuidar el ritmo") {
                    if progress.currentStage != .facil {
                        Button("Volver a un paso más sencillo") {
                            if let previous = progress.currentStage.previous {
                                store.returnToStage(chainID, stage: previous)
                            }
                        }
                    }
                    if progress.isActive {
                        Button("Pausar este hábito") {
                            _ = store.setActive(chainID, active: false)
                        }
                    } else {
                        Button("Activar este hábito") {
                            _ = store.setActive(chainID, active: true)
                        }
                    }
                    Text("Pausar o volver atrás no quita experiencia, flores ni la etapa más alta alcanzada.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle(chain.title)
            .onAppear { cueDraft = store.cue(for: chain) }
        } else {
            Text("No encontramos este hábito.")
        }
    }
}
