import SwiftUI

struct ReadingSpellView: View {
    @EnvironmentObject private var store: MissionStore

    var body: some View {
        Group {
            if let campaign = SpellCampaign.bundled,
               let page = campaign.current(store.spell, today: store.spellDay) {
                SpellBattle(campaign: campaign, page: page)
                    .id(page.id)
            } else {
                ContentUnavailableView("Lectura no disponible", systemImage: "book.closed",
                                       description: Text("Tu progreso se conserva."))
            }
        }
        .navigationTitle("Hechizo de lectura")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct SpellBattle: View {
    @EnvironmentObject private var store: MissionStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("spell.byPassage") private var byPassage = false
    @AppStorage("spell.pace") private var speed: ReadingSpeed = .normal
    @State private var showEarlier = false
    @State private var engine = ReadingSpellEngine()

    let campaign: SpellCampaign
    let page: SpellPage
    private var state: SpellProgress { store.progress(for: page) }
    private var won: Bool { state.victories.contains(page.id) }
    private var complete: Bool { state.offset == page.words.count }
    private var accessible: Bool { byPassage || voiceOver }
    private let gold = Color(hex: "#ffd24d")
    private let ink = Color(hex: "#3b2a1a")

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 14) {
                    SpellStage(progress: state, finalRound: complete || won, won: won)
                        .id("stage")
                    if won {
                        victory
                    } else {
                        encounter
                        Button("Posponer") {
                            play(.postpone)
                            dismiss()
                        }
                    }
                    credits
                }
                .padding(16)
            }
            .onChange(of: complete) { proxy.scrollTo("stage", anchor: .top) }
            .onChange(of: state.reviewing) { proxy.scrollTo("stage", anchor: .top) }
            .onChange(of: state.failed) { proxy.scrollTo("stage", anchor: .top) }
            .onChange(of: won) { proxy.scrollTo("stage", anchor: .top) }
        }
        .buttonStyle(.bordered)
        .tint(gold)
        .foregroundStyle(Color(hex: "#f4f1de"))
        .background(Color(hex: "#171226").ignoresSafeArea())
        .onChange(of: scenePhase) { engine.lift() }
        .onChange(of: accessible) { engine = ReadingSpellEngine() }
        .onChange(of: speed) { engine.lift() }
        .onChange(of: showEarlier) { engine.lift() }
    }

    @ViewBuilder private var encounter: some View {
        if state.failed {
            mini("¡El hechizo falló! Avanzaste muy rápido. Solo pierdes un corazón de este combate. Repite el tramo cuando quieras.")
            Text("Fallos de ritmo · \(state.faults)")
            Button(state.hearts == 0 ? "Recuperar los 3 corazones y reintentar" : "Reintentar tramo") {
                engine = ReadingSpellEngine()
                play(.retry)
            }
        } else if state.reviewing {
            if state.misses > 0 {
                mini("Volvamos al texto. Conservas tus corazones y todo lo leído.")
            }
            Button("Volver a la pregunta") { play(.returnToQuestion) }
            paper { Text(page.text).font(.system(.body, design: .serif)) }
            Button("Responder de nuevo") { play(.returnToQuestion) }
        } else if complete {
            quiz
        } else if let part = page.ranges.firstIndex(where: { $0.contains(state.offset) }) {
            reading(part)
        }
    }

    private func reading(_ part: Int) -> some View {
        let range = page.ranges[part]
        return VStack(spacing: 12) {
            if part == 0 {
                mini("¡Oh, no! El Rey Demonio ha decidido atacar el reino con sus comandantes. ¡Recita el hechizo!")
            }
            Text("Pág. \(page.number) · Tramo \(part + 1) de \(page.passages.count)")
                .font(.custom("VT323", size: 22))
            ProgressView(value: Double(state.offset), total: Double(page.words.count))
                .accessibilityLabel("Hechizo")
            paper {
                if accessible {
                    Text(page.passages[part]).font(.system(.title3, design: .serif))
                } else {
                    WordCanvas(words: page.words, range: range, highlighted: state.offset,
                               onTouch: { point, frames in trace(point, frames: frames, range: range) },
                               onLift: { engine.lift() })
                        .id(range.lowerBound)
                }
            }
            if accessible {
                Button("He leído el tramo \(part + 1)") {
                    guard state.offset < range.upperBound else { return }
                    play(.readPassage)
                }
            } else {
                Text("Sigue la palabra subrayada con el dedo. Puedes parar y releer. Solo ir demasiado rápido cuesta un corazón.")
                    .font(.subheadline)
                Picker("Límite de ritmo", selection: $speed) {
                    ForEach(ReadingSpeed.allCases) { choice in Text(choice.rawValue).tag(choice) }
                }
                .pickerStyle(.segmented)
                .environment(\.colorScheme, .dark)
                Text("Límite orientativo · \(Int(speed.wordsPerSecond * 60)) palabras/min")
                    .font(.caption)
            }
            if part > 0 {
                DisclosureGroup("Releer los tramos anteriores", isExpanded: $showEarlier) {
                    paper {
                        Text(page.passages.prefix(part).joined(separator: "\n\n"))
                            .font(.system(.body, design: .serif))
                    }
                }
            }
            if voiceOver {
                Text("Lectura por tramos con VoiceOver").font(.caption)
            } else {
                Toggle("Leer por tramos sin trazar", isOn: $byPassage)
            }
        }
    }

    private func trace(_ point: CGPoint, frames: [Int: CGRect], range: Range<Int>) {
        let snapshot = state
        guard scenePhase == .active, !accessible, !snapshot.failed,
              !won, range.contains(snapshot.offset) else { return }
        let result = engine.move(to: point, frames: frames, nextWord: snapshot.offset,
                                 now: ProcessInfo.processInfo.systemUptime, speed: speed)
        guard result != .ignored else { return }
        if case .advance(let count) = result, snapshot.offset + count == range.upperBound {
            engine.lift()
        }
        store.play(.trace(result), page: page, in: campaign, expecting: snapshot)
    }

    private var quiz: some View {
        let snapshot = state
        return VStack(spacing: 12) {
            mini("¡Último golpe! \(page.question)")
            ForEach(page.options.indices, id: \.self) { choice in
                Button {
                    store.play(.answer(choice), page: page, in: campaign, expecting: snapshot)
                } label: {
                    Text(page.options[choice]).frame(maxWidth: .infinity, minHeight: 38)
                }
            }
            Button("Volver a leer") { play(.review) }
        }
    }

    private var victory: some View {
        VStack(spacing: 12) {
            mini("¡Golpe final al Rey Demonio! Has defendido el reino Esmeralda.")
            Text("30 XP recibidos · Página \(page.number) completada").bold().foregroundStyle(gold)
            paper { Text("«\(page.evidence)»").font(.system(.body, design: .serif)) }
            if state.victories.count == campaign.pages.count {
                Text("Completaste las cinco páginas de esta colección. Puedes seguir leyendo libremente.")
            } else {
                Text("El próximo hechizo estará disponible otro día.")
            }
            NavigationLink {
                BookReader(book: campaign.book, jump: page.number + 1)
            } label: {
                Label("Seguir leyendo", systemImage: "book")
            }
            Text("PDF en inglés · Requiere conexión la primera vez. Se conserva tu marcador.")
                .font(.caption)
            Button("Volver al reino") { dismiss() }
        }
    }

    private var credits: some View {
        VStack(spacing: 4) {
            Text("\(campaign.book.title) · \(campaign.book.author)")
            Text("PDF · pág. \(page.number) · Traducción propia de Bloom")
            if let source = campaign.book.edition?.source {
                Link("Fuente · Zen Habits", destination: source)
            }
        }
        .font(.caption)
        .multilineTextAlignment(.center)
    }

    private func play(_ action: SpellAction) {
        store.play(action, page: page, in: campaign, expecting: state)
    }

    private func mini(_ line: String) -> some View {
        HStack(alignment: .top) {
            SpellSprite(kind: .mini).frame(width: 40, height: 36).accessibilityLabel("Mini")
            Text(line).font(.custom("VT323", size: 22, relativeTo: .body))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(10)
        .background(Color(hex: "#30214c"))
        .overlay(Rectangle().stroke(Color(hex: "#b7a1ee"), lineWidth: 2))
    }

    private func paper<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .foregroundStyle(ink)
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 120, alignment: .topLeading)
            .background(Color(hex: "#f3e3bd"))
            .overlay(Rectangle().stroke(ink, lineWidth: 4))
    }
}

private struct WordCanvas: View {
    let words: [String]
    let range: Range<Int>
    let highlighted: Int
    let onTouch: (CGPoint, [Int: CGRect]) -> Void
    let onLift: () -> Void
    @State private var frames: [Int: CGRect] = [:]
    @GestureState private var tracing = false

    var body: some View {
        FlowLayout(spacing: 6) {
            ForEach(range, id: \.self) { index in
                Text(words[index])
                    .font(.system(.title3, design: .serif))
                    .underline(index == highlighted)
                    .padding(.horizontal, 3)
                    .padding(.vertical, 4)
                    .background(index < highlighted ? Color(hex: "#ffd24d") : Color.clear)
                    .background(
                        GeometryReader { geo in
                            Color.clear.preference(key: WordFrameKey.self,
                                                   value: [index: geo.frame(in: .named("paper"))])
                        }
                    )
            }
        }
        .coordinateSpace(name: "paper")
        .onPreferenceChange(WordFrameKey.self) { value in
            if frames != value { onLift(); frames = value }
        }
        .contentShape(Rectangle())
        .highPriorityGesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .named("paper"))
                .updating($tracing) { _, active, _ in active = true }
                .onChanged { value in onTouch(value.location, frames) }
                .onEnded { _ in onLift() }
        )
        .onChange(of: tracing) { if !tracing { onLift() } }
        .onDisappear { onLift() }
    }
}

private struct WordFrameKey: PreferenceKey {
    static var defaultValue: [Int: CGRect] = [:]
    static func reduce(value: inout [Int: CGRect], nextValue: () -> [Int: CGRect]) {
        value.merge(nextValue(), uniquingKeysWith: { $1 })
    }
}

private struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 320
        return layout(in: width.isFinite ? width : 320, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = layout(in: bounds.width, subviews: subviews)
        for (index, origin) in result.origins.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + origin.x, y: bounds.minY + origin.y),
                proposal: ProposedViewSize(width: bounds.width, height: nil)
            )
        }
    }

    private func layout(in maxWidth: CGFloat, subviews: Subviews) -> (origins: [CGPoint], size: CGSize) {
        var origins: [CGPoint] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(ProposedViewSize(width: maxWidth, height: nil))
            if x > 0 && x + size.width > maxWidth {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            origins.append(CGPoint(x: x, y: y))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return (origins, CGSize(width: maxWidth, height: y + rowHeight))
    }
}
