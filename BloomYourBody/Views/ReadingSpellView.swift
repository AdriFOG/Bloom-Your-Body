import SwiftUI

struct ReadingSpellView: View {
    @EnvironmentObject var store: MissionStore
    @State private var engine = ReadingSpellEngine()
    @State private var message = "Desliza el dedo sobre el texto, palabra por palabra."
    @State private var highlighted = 0
    @State private var boss = "👹"
    @State private var shake = false
    @State private var quiz = false
    @State private var won = false
    @State private var awarded = false

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                Text(boss)
                    .font(.system(size: 52))
                    .offset(x: shake ? 12 : 0)
                    .rotationEffect(.degrees(shake ? 15 : 0))
                Text("Comandante de la Pereza")
                    .font(.custom("VT323", size: 24))
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Rectangle().stroke(Color(hex: "#f4f1de"), lineWidth: 2)
                        Rectangle()
                            .fill(Color(hex: "#e0455a"))
                            .frame(width: geo.size.width * engine.lifePercent / 100)
                    }
                }
                .frame(height: 12)

                paper
                    .padding(14)
                    .frame(maxWidth: .infinity, minHeight: 190, alignment: .topLeading)
                    .background(Color(hex: "#f3e3bd"))
                    .overlay(Rectangle().stroke(Color(hex: "#3b2a1a"), lineWidth: 4))

                Text(message)
                    .font(.custom("VT323", size: 22))
                    .multilineTextAlignment(.center)
                    .frame(minHeight: 50)

                if !quiz && !won {
                    HStack {
                        Text("Velocidad:")
                            .font(.custom("VT323", size: 22))
                        ForEach(ReadingSpeed.allCases) { speed in
                            Button(speed.rawValue) {
                                engine.speed = speed
                            }
                            .font(.custom("VT323", size: 20))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(engine.speed == speed ? Color(hex: "#ffd24d") : Color.clear)
                            .foregroundStyle(engine.speed == speed ? Color(hex: "#3b2a1a") : Color(hex: "#f4f1de"))
                            .overlay(Rectangle().stroke(Color(hex: "#f4f1de"), lineWidth: 2))
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(Color(hex: "#171226").ignoresSafeArea())
        .foregroundStyle(Color(hex: "#f4f1de"))
        .navigationTitle("Hechizo de lectura")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { reset(keepAward: true) }
    }

    @ViewBuilder
    private var paper: some View {
        if won {
            Button("Jugar otra vez") { reset(keepAward: false) }
                .font(.custom("VT323", size: 22))
                .foregroundStyle(Color(hex: "#3b2a1a"))
        } else if quiz {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(ReadingSpellEngine.quizOptions.enumerated()), id: \.offset) { _, option in
                    Button(option.0) { answer(option.1) }
                        .font(.custom("VT323", size: 22))
                        .foregroundStyle(Color(hex: "#3b2a1a"))
                }
            }
        } else {
            WordCanvas(words: engine.words, highlighted: highlighted, onSelect: handle)
        }
    }

    private func handle(_ index: Int) {
        let now = Date().timeIntervalSince1970
        guard let status = engine.move(to: index, now: now) else { return }
        message = status
        if status.contains("falló") {
            highlighted = 0
            return
        }
        highlighted = engine.finishedParagraphs ? 0 : engine.nextWord
        if status == "¡Rayo lanzado!" {
            shakeBoss()
            highlighted = 0
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
                if !engine.finishedParagraphs {
                    message = "Siguiente párrafo."
                }
            }
        }
        if engine.finishedParagraphs {
            quiz = true
            boss = "😵"
        }
    }

    private func answer(_ correct: Bool) {
        if !correct {
            message = "Mini: Casi. Prueba otra vez."
            return
        }
        boss = "✨"
        message = "¡Comandante vencido! +30 XP"
        won = true
        quiz = false
        if !awarded {
            store.addXP(30)
            awarded = true
        }
    }

    private func reset(keepAward: Bool) {
        engine = ReadingSpellEngine()
        message = keepAward ? "Desliza el dedo sobre el texto, palabra por palabra." : "Desliza el dedo sobre el texto."
        highlighted = 0
        boss = "👹"
        quiz = false
        won = false
        if !keepAward { awarded = false }
    }

    private func shakeBoss() {
        withAnimation(.easeOut(duration: 0.2)) { shake = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            withAnimation(.easeOut(duration: 0.2)) { shake = false }
        }
    }
}

private struct WordCanvas: View {
    let words: [String]
    let highlighted: Int
    let onSelect: (Int) -> Void
    @State private var frames: [Int: CGRect] = [:]

    var body: some View {
        FlowLayout(spacing: 6) {
            ForEach(Array(words.enumerated()), id: \.offset) { index, word in
                Text(word)
                    .font(.system(size: 21, design: .serif))
                    .foregroundStyle(Color(hex: "#3b2a1a"))
                    .padding(.horizontal, 4)
                    .padding(.vertical, 4)
                    .background(index < highlighted ? Color(hex: "#ffd24d") : Color.clear)
                    .background(
                        GeometryReader { geo in
                            Color.clear.preference(
                                key: WordFrameKey.self,
                                value: [index: geo.frame(in: .named("paper"))]
                            )
                        }
                    )
            }
        }
        .coordinateSpace(name: "paper")
        .onPreferenceChange(WordFrameKey.self) { frames = $0 }
        .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .named("paper"))
                .onChanged { value in
                    if let index = frames.first(where: { $0.value.insetBy(dx: -4, dy: -4).contains(value.location) })?.key {
                        onSelect(index)
                    }
                }
        )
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
        layout(in: proposal.width ?? 320, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = layout(in: bounds.width, subviews: subviews)
        for (index, origin) in result.origins.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + origin.x, y: bounds.minY + origin.y),
                proposal: .unspecified
            )
        }
    }

    private func layout(in maxWidth: CGFloat, subviews: Subviews) -> (origins: [CGPoint], size: CGSize) {
        var origins: [CGPoint] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var width: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > maxWidth {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            origins.append(CGPoint(x: x, y: y))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            width = max(width, x)
        }
        return (origins, CGSize(width: max(width, maxWidth), height: y + rowHeight))
    }
}
