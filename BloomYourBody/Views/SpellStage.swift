import SwiftUI

struct SpellStage: View {
    @EnvironmentObject private var heroes: HeroStore
    @EnvironmentObject private var store: MissionStore
    @Environment(\.accessibilityReduceMotion) private var reduced
    let progress: SpellProgress
    let finalRound: Bool
    let won: Bool

    private var target: String { finalRound ? "Rey Demonio" : "Comandante de la Pereza" }
    private let gold = Color(hex: "#ffd24d")

    var body: some View {
        VStack(spacing: 4) {
            HStack {
                HeroSpriteView(hero: heroes.hero, level: store.level)
                    .frame(width: 45, height: 60)
                VStack(spacing: 4) {
                    Text(won ? "¡Oz está a salvo!" : target)
                        .font(.custom("VT323", size: 22))
                        .multilineTextAlignment(.center)
                    HStack(spacing: 6) {
                        ForEach(0..<3, id: \.self) { index in
                            Image(systemName: index < progress.hearts ? "heart.fill" : "heart")
                                .foregroundStyle(Color(hex: "#ff829c"))
                        }
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Salud del combate, \(progress.hearts) de 3")
                }
                .frame(maxWidth: .infinity)
                enemy
            }
            if !reduced {
                GeometryReader { geometry in
                    HStack(spacing: 3) {
                        ForEach(0..<5, id: \.self) { i in
                            Rectangle().fill(i.isMultiple(of: 2) ? gold : Color.white)
                                .frame(width: CGFloat(3 + i), height: CGFloat(3 + i))
                                .offset(y: i.isMultiple(of: 2) ? -2 : 2)
                        }
                    }
                    .phaseAnimator([0, 1, 2], trigger: won ? -1 : progress.offset) { sparks, phase in
                        sparks
                            .scaleEffect(won ? 1.7 : 1)
                            .offset(x: phase == 0 ? 16 : max(16, geometry.size.width - 54),
                                    y: phase == 0 ? 0 : -30)
                            .opacity(phase == 1 ? 1 : 0)
                    } animation: { phase in
                        phase == 1 ? .easeOut(duration: won ? 0.42 : 0.18) : .linear(duration: 0.1)
                    }
                }
                .frame(height: 6)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
    }

    private var enemy: some View {
        SpellSprite(kind: finalRound ? .king : .commander)
            .frame(width: 56, height: 56)
            .accessibilityHidden(true)
            .phaseAnimator([0, 1, 2], trigger: won) { sprite, phase in
                let struck = won && phase == 1 && !reduced
                sprite.rotationEffect(.degrees(struck ? 32 : 0))
                    .offset(x: struck ? 11 : 0, y: struck ? -8 : 0)
                    .opacity(won && phase != 1 ? 0.38 : 1)
            } animation: { phase in
                reduced ? nil : .easeOut(duration: 0.26).delay(phase == 1 ? 0.25 : 0)
            }
    }
}

struct SpellSprite: View {
    enum Kind { case mini, commander, king }
    let kind: Kind

    private var rows: [String] {
        switch kind {
        case .mini:
            return [".....ppp.....", "....ppppp....", "ww..psssp..ww", "www.psksk.www",
                    ".ww.psssp.ww.", "..ww.ppp.ww..", ".ww.sgggs.ww.", "....ggggg....",
                    "...ggggggg...", ".....s.s.....", "....pp.pp...."]
        case .commander:
            return ["..v.......v..", "..vv.....vv..", "..vvvvvvvvv..", "...vkkkkkv...",
                    "..vkwwwkwkv..", "..vkkkkkkkv..", "...vvvyvvv...", "..vvvvyvvvv..",
                    ".vvvkkvkkvvv.", ".vvkkkkkkkvv.", "..vv.....vv.."]
        case .king:
            return ["..y...y...y..", "..yy.yyy.yy..", "r.yyyyyyyyy.r", "rr.rrrrrrr.rr",
                    ".rrkkkkkkkrr.", "..kkyykyykk..", "..rkkkkkkkr..", ".rrrwykywrrr.",
                    "rrkrkkykkrkrr", "rkkkrrrrrkkkr", "rrr.......rrr"]
        }
    }

    var body: some View {
        Canvas { context, size in
            let colors: [Character: String] = [
                "p": "#e0679b", "s": "#ffd9b8", "g": "#3fbf7f", "k": "#29183f",
                "v": "#ab87fa", "r": "#e0455a", "y": "#ffd24d", "w": "#c9fbff"
            ]
            let unit = floor(min(size.width / 13, size.height / 11))
            for (y, row) in rows.enumerated() {
                for (x, pixel) in row.enumerated() {
                    guard let color = colors[pixel] else { continue }
                    let rect = CGRect(x: CGFloat(x) * unit, y: CGFloat(y) * unit, width: unit, height: unit)
                    context.fill(Path(rect), with: .color(Color(hex: color)))
                }
            }
        }
    }
}
