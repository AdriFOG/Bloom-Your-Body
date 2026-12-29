import SwiftUI

struct HeroSpriteView: View {
    let hero: Hero
    var level: Int = 1
    var showBrooch: Bool = true

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width / 48, size.height / 64)
            let origin = CGPoint(
                x: (size.width - 48 * scale) / 2,
                y: (size.height - 64 * scale) / 2
            )
            context.translateBy(x: origin.x, y: origin.y)
            context.scaleBy(x: scale, y: scale)
            HeroPainter.draw(hero: hero, level: level, showBrooch: showBrooch, context: &context)
        }
        .background(Color(hex: "#fffdf6"))
        .overlay(Rectangle().stroke(Color(hex: "#1f7a55"), lineWidth: 3))
        .accessibilityLabel(hero.isCreated ? "Héroe \(hero.name)" : "Vista previa del héroe")
    }
}

private enum HeroPainter {
    static func draw(hero: Hero, level: Int, showBrooch: Bool, context: inout GraphicsContext) {
        let skin = Hero.skins[safe: hero.skin] ?? Hero.skins[1]
        let hair = Hero.hairColors[safe: hero.hairColor] ?? Hero.hairColors[1]
        let eyes = Hero.eyeColors[safe: hero.eyes] ?? Hero.eyeColors[0]
        let style = hero.hair
        let clothes = hero.clothes

        fill(&context, 12, 60, 24, 2, "#00000022")
        if clothes == 1 { fill(&context, 12, 33, 24, 22, "#a8323a") }
        if style == 1 { fill(&context, 11, 10, 26, 30, hair) }
        if style == 3 {
            fill(&context, 6, 18, 7, 18, hair)
            fill(&context, 35, 18, 7, 18, hair)
        }
        fill(&context, 18, 48, 5, 11, clothes == 2 ? skin : "#394a6b")
        fill(&context, 25, 48, 5, 11, clothes == 2 ? skin : "#394a6b")
        fill(&context, 16, 57, 7, 4, "#6b3f22")
        fill(&context, 25, 57, 7, 4, "#6b3f22")
        let shirt = ["#2f8f55", "#4a5a8c", "#d9588a"][safe: clothes] ?? "#2f8f55"
        fill(&context, 16, 33, 16, 16, shirt)
        if clothes == 2 {
            fill(&context, 14, 45, 20, 4, shirt)
            fill(&context, 12, 49, 24, 4, shirt)
        } else {
            fill(&context, 16, 46, 16, 2, "#6b3f22")
        }
        fill(&context, 12, 34, 4, 8, shirt)
        fill(&context, 32, 34, 4, 8, shirt)
        fill(&context, 12, 42, 4, 7, skin)
        fill(&context, 32, 42, 4, 7, skin)
        fill(&context, 21, 31, 6, 4, skin)
        fill(&context, 15, 11, 18, 21, skin)
        fill(&context, 13, 14, 22, 15, skin)
        if style == 4 {
            fill(&context, 15, 11, 18, 3, hair)
        } else {
            fill(&context, 15, 7, 18, 8, hair)
            fill(&context, 13, 10, 22, 6, hair)
            fill(&context, 13, 16, 3, style == 1 ? 14 : 6, hair)
            fill(&context, 32, 16, 3, style == 1 ? 14 : 6, hair)
        }
        if style == 2 {
            for (x, y) in [(11, 8), (15, 4), (21, 3), (27, 4), (32, 8), (10, 14), (33, 14), (10, 20), (33, 20)] {
                fill(&context, Double(x), Double(y), 6, 6, hair)
            }
        }
        for x in [18.0, 26.0] {
            fill(&context, x, 20, 4, 5, eyes)
            fill(&context, x, 20, 2, 2, "#fff")
        }
        fill(&context, 15, 25, 3, 2, "#ff8fa3")
        fill(&context, 30, 25, 3, 2, "#ff8fa3")
        fill(&context, 21, 28, 6, 1, "#a0413c")
        if hero.glasses == 1 {
            for x in [17.0, 25.0] {
                fill(&context, x, 19, 6, 1, "#222")
                fill(&context, x, 25, 6, 1, "#222")
                fill(&context, x, 19, 1, 7, "#222")
                fill(&context, x + 5, 19, 1, 7, "#222")
            }
            fill(&context, 23, 21, 2, 1, "#222")
        }
        if showBrooch {
            drawBrooch(&context, stage: BloomStage(level: level))
        }
    }

    private static func drawBrooch(_ context: inout GraphicsContext, stage: BloomStage) {
        switch stage {
        case .seed:
            fill(&context, 28, 37, 3, 4, "#8d5524")
            fill(&context, 29, 38, 1, 1, "#f1c27d")
        case .sprout:
            fill(&context, 29, 36, 1, 6, "#2f8f55")
            fill(&context, 27, 36, 3, 2, "#5fd39a")
            fill(&context, 30, 35, 3, 2, "#5fd39a")
        case .bud:
            fill(&context, 29, 38, 1, 4, "#2f8f55")
            fill(&context, 27, 35, 5, 4, "#e0679b")
            fill(&context, 28, 34, 3, 2, "#ffd1ec")
        case .flower:
            fill(&context, 29, 39, 1, 3, "#2f8f55")
            fill(&context, 27, 36, 2, 2, "#ff8fa3")
            fill(&context, 30, 36, 2, 2, "#ff8fa3")
            fill(&context, 28, 34, 3, 2, "#ff8fa3")
            fill(&context, 28, 38, 3, 2, "#ff8fa3")
            fill(&context, 29, 36, 2, 2, "#ffd966")
        }
    }

    private static func fill(_ context: inout GraphicsContext, _ x: Double, _ y: Double, _ w: Double, _ h: Double, _ color: String) {
        context.fill(Path(CGRect(x: x, y: y, width: w, height: h)), with: .color(Color(hex: color)))
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
