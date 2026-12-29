import SwiftUI

struct HabitOnboardingView: View {
    @EnvironmentObject var store: MissionStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    var reopening: Bool = false
    var embedsNavigation: Bool = true

    @State private var step = 0
    @State private var areas: [String] = []
    @State private var momento = ""
    @State private var energia = ""
    @State private var anclas: [String] = []
    @State private var situaciones: [String] = []
    @State private var ritmo = ""
    @State private var suggested: [String] = []
    @State private var discarded: [String] = []
    @State private var changesUsed = 0
    @State private var replacingID: String?
    @State private var answers = MiniTalkAnswers.skip

    var body: some View {
        Group {
            if embedsNavigation {
                NavigationStack { content }
            } else {
                content
            }
        }
    }

    // Fixed light backgrounds were unreadable with the system dark appearance.
    private var pageBackground: Color {
        colorScheme == .dark ? Color(hex: "#152821") : Color(hex: "#e8f4ea")
    }

    private var cardBackground: Color {
        colorScheme == .dark ? Color(hex: "#203b30") : Color.white.opacity(0.8)
    }

    private var borderColor: Color {
        colorScheme == .dark ? Color(hex: "#86d7ad") : Color(hex: "#1f7a55")
    }

    private var content: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Mini")
                    .font(.custom("VT323", size: 28))
                Text(miniLine)
                    .font(.body)

                if step < 6 {
                    questionCard
                } else {
                    resultCard
                }

                Button("Prefiero empezar ya") {
                    finish(with: HabitAssigner.assign(.skip))
                }
                .font(.subheadline)

                if reopening {
                    Button("Volver al catálogo") { dismiss() }
                        .font(.subheadline)
                }
            }
            .padding(16)
        }
        .background(pageBackground.ignoresSafeArea())
        .navigationTitle(reopening ? "Charla con Mini" : "El camino empieza aquí")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(pageBackground, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(colorScheme, for: .navigationBar)
    }

    private var miniLine: String {
        if step < 6 {
            return "Mini: Vamos con calma. Seis preguntas cortas y te propongo seis hábitos para este tramo del camino."
        }
        return "Mini: Estos seis hábitos te acompañan al empezar. Los diarios caben en el día; los demás esperan su momento."
    }

    @ViewBuilder
    private var questionCard: some View {
        let question = questions[step]
        VStack(alignment: .leading, spacing: 10) {
            Text("Pregunta \(step + 1) de 6")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(question.title)
                .font(.title3.bold())
            Text(question.hint)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            ForEach(question.options, id: \.id) { option in
                Button {
                    choose(option.id)
                } label: {
                    HStack {
                        Image(systemName: isSelected(option.id) ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(borderColor)
                        Text(option.label)
                            .foregroundStyle(.primary)
                            .multilineTextAlignment(.leading)
                        Spacer()
                    }
                    .padding(10)
                    .background(cardBackground)
                    .overlay(Rectangle().stroke(borderColor, lineWidth: isSelected(option.id) ? 3 : 1))
                }
                .buttonStyle(.plain)
            }

            if question.multi {
                Button("Seguir") { advance() }
                    .buttonStyle(.borderedProminent)
                    .tint(Color(hex: "#1f7a55"))
                    .disabled(!canAdvance)
            }
        }
    }

    private var resultCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Tus seis hábitos")
                .font(.title3.bold())

            habitGroup(title: "Cada día", ids: suggested.filter { HabitAssigner.isDaily($0) })
            habitGroup(title: "Cuando ocurran o una vez por semana", ids: suggested.filter { !HabitAssigner.isDaily($0) })

            if let replacingID, let chain = HabitCatalog.chain(id: replacingID) {
                Text("Mini: Estas son tres alternativas para cambiar «\(chain.title)».")
                    .font(.subheadline)
                ForEach(HabitAssigner.alternatives(answers: answers, selected: suggested, discarded: discarded), id: \.self) { id in
                    if let alternative = HabitCatalog.chain(id: id) {
                        Button {
                            replace(replacingID, with: id)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(alternative.title).font(.headline)
                                Text(alternative.step(for: .facil).title)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(10)
                            .background(cardBackground)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Text("Puedes cambiar hasta 2 hábitos. Te quedan \(HabitAssigner.maxChanges - changesUsed).")
                .font(.caption)
                .foregroundStyle(.secondary)

            Button("Aceptar y empezar") {
                finish(with: suggested)
            }
            .buttonStyle(.borderedProminent)
            .tint(Color(hex: "#1f7a55"))
        }
    }

    private func habitGroup(title: String, ids: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
            if ids.isEmpty {
                Text("Ninguno en este grupo.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            ForEach(ids, id: \.self) { id in
                if let chain = HabitCatalog.chain(id: id) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(chain.title).font(.headline)
                            Text(chain.step(for: .facil).title)
                                .font(.caption)
                            Text(chain.step(for: .facil).cadence.title)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if changesUsed < HabitAssigner.maxChanges {
                            Button("Cambiar") { replacingID = id }
                                .font(.caption)
                        }
                    }
                    .padding(10)
                    .background(cardBackground)
                }
            }
        }
    }

    private var questions: [TalkQuestion] {
        [
            TalkQuestion(
                title: "¿Qué te gustaría cuidar primero en este camino?",
                hint: "Elige hasta tres áreas, o «Un poco de todo». No hay respuestas incorrectas.",
                multi: true,
                options: [
                    .init(id: "salud", label: "Salud: descansar, moverme y comer con calma"),
                    .init(id: "higiene", label: "Higiene: cuidar mi cuerpo y mi espacio"),
                    .init(id: "autoestima", label: "Autoestima: tratarme con más cariño"),
                    .init(id: "economia", label: "Economía: ordenar mis gastos con calma"),
                    .init(id: "psicologia", label: "Psicología: encontrar calma y claridad"),
                    .init(id: "todo", label: "Un poco de todo")
                ]
            ),
            TalkQuestion(
                title: "¿En qué momento del día te resulta más fácil darte un pequeño cuidado?",
                hint: "Así tus primeros hábitos caen en el momento que mejor te acompaña.",
                multi: false,
                options: [
                    .init(id: "manana", label: "Por la mañana"),
                    .init(id: "tarde", label: "Por la tarde"),
                    .init(id: "noche", label: "Por la noche"),
                    .init(id: "variable", label: "Cambia según el día")
                ]
            ),
            TalkQuestion(
                title: "¿Con cuánta energía te gustaría empezar hoy?",
                hint: "No hay una respuesta mejor que otra. Solo ajustamos el tamaño del primer paso.",
                multi: false,
                options: [
                    .init(id: "poca", label: "Con poca energía: prefiero cosas muy cortas"),
                    .init(id: "normal", label: "Con energía normal"),
                    .init(id: "muchas", label: "Con ganas de probar varias cosas")
                ]
            ),
            TalkQuestion(
                title: "¿Qué momentos ya forman parte de casi todos tus días?",
                hint: "Los usaremos como señales para que cada hábito llegue solo, sin tener que acordarte.",
                multi: true,
                options: [
                    .init(id: "levantar", label: "Cuando me levanto"),
                    .init(id: "comer", label: "Cuando como o preparo la mesa"),
                    .init(id: "noche", label: "Cuando me preparo para dormir"),
                    .init(id: "sentado", label: "Cuando termino un rato sentado o una tarea"),
                    .init(id: "cerrar", label: "Cuando cierro el día"),
                    .init(id: "ninguna", label: "Ninguno en especial")
                ]
            ),
            TalkQuestion(
                title: "¿Hay situaciones que aparecen de vez en cuando y te gustaría acompañar con calma?",
                hint: "Estos hábitos no son de todos los días: aparecen solo cuando ocurre su momento.",
                multi: true,
                options: [
                    .init(id: "critica", label: "Cuando me critico o dudo de mí"),
                    .init(id: "peticion", label: "Cuando alguien me pide algo"),
                    .init(id: "compra", label: "Cuando veo una compra o una promoción"),
                    .init(id: "pantallas", label: "Cuando el teléfono me interrumpe"),
                    .init(id: "tension", label: "Cuando noto tensión o una preocupación"),
                    .init(id: "dinero", label: "Cuando recibo dinero o pienso en un imprevisto"),
                    .init(id: "ninguna", label: "Ninguna por ahora")
                ]
            ),
            TalkQuestion(
                title: "¿Cómo quieres repartir tus seis hábitos?",
                hint: "Siempre habrá al menos dos hábitos que no son diarios, para que el día se sienta ligero.",
                multi: false,
                options: [
                    .init(id: "mezcla", label: "Una mezcla: algunos cada día y otros cuando ocurran o una vez por semana"),
                    .init(id: "diarios", label: "Prefiero más hábitos de cada día"),
                    .init(id: "mini", label: "Mini, decide tú el reparto")
                ]
            )
        ]
    }

    private var canAdvance: Bool {
        switch step {
        case 0: return !areas.isEmpty
        case 3: return !anclas.isEmpty
        case 4: return !situaciones.isEmpty
        default: return true
        }
    }

    private func isSelected(_ id: String) -> Bool {
        switch step {
        case 0: return areas.contains(id)
        case 1: return momento == id
        case 2: return energia == id
        case 3: return anclas.contains(id)
        case 4: return situaciones.contains(id)
        case 5: return ritmo == id
        default: return false
        }
    }

    private func choose(_ id: String) {
        switch step {
        case 0:
            if id == "todo" {
                areas = ["todo"]
            } else {
                areas.removeAll { $0 == "todo" }
                if areas.contains(id) {
                    areas.removeAll { $0 == id }
                } else if areas.count < 3 {
                    areas.append(id)
                }
            }
        case 1:
            momento = id
            advance()
        case 2:
            energia = id
            advance()
        case 3:
            toggleExclusive(&anclas, id: id, exclusive: "ninguna")
        case 4:
            toggleExclusive(&situaciones, id: id, exclusive: "ninguna")
        case 5:
            ritmo = id
            advance()
        default:
            break
        }
    }

    private func toggleExclusive(_ values: inout [String], id: String, exclusive: String) {
        if id == exclusive {
            values = [exclusive]
            return
        }
        values.removeAll { $0 == exclusive }
        if values.contains(id) {
            values.removeAll { $0 == id }
        } else {
            values.append(id)
        }
    }

    private func advance() {
        if step < 5 {
            step += 1
            return
        }
        answers = MiniTalkAnswers(
            areas: areas.isEmpty ? ["todo"] : areas,
            momento: momento.isEmpty ? "variable" : momento,
            energia: energia.isEmpty ? "normal" : energia,
            anclas: anclas.isEmpty ? ["ninguna"] : anclas,
            situaciones: situaciones.isEmpty ? ["ninguna"] : situaciones,
            ritmo: ritmo.isEmpty ? "mini" : ritmo
        )
        suggested = HabitAssigner.assign(answers)
        discarded = []
        changesUsed = 0
        replacingID = nil
        step = 6
    }

    private func replace(_ oldID: String, with newID: String) {
        guard changesUsed < HabitAssigner.maxChanges,
              let index = suggested.firstIndex(of: oldID) else { return }
        suggested[index] = newID
        discarded.append(oldID)
        changesUsed += 1
        replacingID = nil
    }

    private func finish(with ids: [String]) {
        if reopening {
            store.applyAssignedHabits(ids)
            dismiss()
        } else {
            store.completeOnboarding(selectedIDs: ids)
        }
    }
}

private struct TalkQuestion {
    let title: String
    let hint: String
    let multi: Bool
    let options: [TalkOption]
}

private struct TalkOption {
    let id: String
    let label: String
}
