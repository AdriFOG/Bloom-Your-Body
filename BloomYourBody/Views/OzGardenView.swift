import SwiftUI

struct OzGardenView: View {
    let flowers: [GardenFlower]
    var compact: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !compact {
                Text("Jardín de Oz")
                    .font(.headline)
                Text(flowers.isEmpty
                     ? "Mini: Cuando conquistes un hábito, plantaremos aquí su flor."
                     : "Mini: Cada hábito conquistado deja una flor distinta en tu jardín.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Canvas { context, size in
                drawGarden(context: &context, size: size)
            }
            .frame(height: compact ? 92 : 168)
            .background(Color(hex: "#d7efc8"))
            .overlay(Rectangle().stroke(Color(hex: "#1f7a55"), lineWidth: 3))
            .accessibilityLabel(gardenLabel)

            if !compact {
                if flowers.isEmpty {
                    Text("Aún no hay flores conquistadas. El broche del héroe sigue creciendo con tu nivel.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 8)], alignment: .leading, spacing: 6) {
                        ForEach(flowers) { flower in
                            HStack(spacing: 6) {
                                PixelFlowerView(flower: flower)
                                    .frame(width: 28, height: 36)
                                Text(flower.name)
                                    .font(.caption)
                            }
                        }
                    }
                }
            }
        }
    }

    private var gardenLabel: String {
        if flowers.isEmpty { return "Jardín de Oz vacío" }
        return "Jardín de Oz con \(flowers.count) flores: " + flowers.map(\.name).joined(separator: ", ")
    }

    private func drawGarden(context: inout GraphicsContext, size: CGSize) {
        fill(&context, 0, size.height * 0.62, size.width, size.height * 0.38, "#7bb35a")
        fill(&context, 0, size.height * 0.58, size.width, 8, "#c9a15b")
        let slots = max(flowers.count, 1)
        let width = size.width / CGFloat(min(max(slots, 5), 10))
        for (index, flower) in flowers.enumerated() {
            let column = index % 10
            let row = index / 10
            let x = 10 + CGFloat(column) * width
            let y = size.height * 0.18 + CGFloat(row) * 52
            drawFlower(&context, flower: flower, origin: CGPoint(x: x, y: y), scale: compact ? 1.4 : 2)
        }
    }

    private func drawFlower(_ context: inout GraphicsContext, flower: GardenFlower, origin: CGPoint, scale: CGFloat) {
        PixelFlowerPainter.draw(flower: flower, context: &context, origin: origin, scale: scale)
    }

    private func fill(_ context: inout GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: String) {
        context.fill(Path(CGRect(x: x, y: y, width: w, height: h)), with: .color(Color(hex: color)))
    }
}

struct PixelFlowerView: View {
    let flower: GardenFlower

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width / 16, size.height / 20)
            PixelFlowerPainter.draw(
                flower: flower,
                context: &context,
                origin: CGPoint(x: (size.width - 16 * scale) / 2, y: 0),
                scale: scale
            )
        }
        .accessibilityLabel(flower.name)
    }
}

enum PixelFlowerPainter {
    static func draw(flower: GardenFlower, context: inout GraphicsContext, origin: CGPoint, scale: CGFloat) {
        func px(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: String) {
            let rect = CGRect(
                x: origin.x + x * scale,
                y: origin.y + y * scale,
                width: w * scale,
                height: h * scale
            )
            context.fill(Path(rect), with: .color(Color(hex: color)))
        }

        px(7, 10, 2, 10, flower.stem)
        px(4, 14, 3, 2, "#5fd39a")
        px(9, 15, 3, 2, "#5fd39a")

        switch flower.shape {
        case .lily:
            px(6, 2, 4, 8, flower.petal)
            px(3, 5, 4, 4, flower.accent)
            px(9, 5, 4, 4, flower.accent)
            px(7, 6, 2, 2, flower.center)
        case .moon:
            px(5, 3, 6, 6, flower.petal)
            px(8, 2, 5, 5, "#fffdf6")
            px(7, 5, 2, 2, flower.center)
        case .sunflower:
            px(4, 3, 8, 8, flower.petal)
            px(6, 5, 4, 4, flower.center)
            px(3, 5, 2, 4, flower.accent)
            px(11, 5, 2, 4, flower.accent)
        case .blossom:
            px(5, 3, 6, 6, flower.petal)
            px(3, 5, 3, 3, flower.accent)
            px(10, 5, 3, 3, flower.accent)
            px(7, 5, 2, 2, flower.center)
        case .daisy:
            px(7, 2, 2, 8, flower.petal)
            px(3, 5, 10, 2, flower.petal)
            px(5, 3, 6, 6, flower.accent)
            px(7, 5, 2, 2, flower.center)
        case .lavender:
            px(6, 2, 4, 3, flower.petal)
            px(5, 5, 6, 3, flower.accent)
            px(6, 8, 4, 2, flower.petal)
        case .violet:
            px(4, 4, 4, 4, flower.petal)
            px(8, 4, 4, 4, flower.accent)
            px(6, 6, 4, 4, flower.petal)
            px(7, 6, 2, 2, flower.center)
        case .rose:
            px(5, 3, 6, 6, flower.petal)
            px(6, 4, 4, 4, flower.accent)
            px(7, 5, 2, 2, flower.center)
        case .heart:
            px(4, 4, 3, 3, flower.petal)
            px(9, 4, 3, 3, flower.petal)
            px(5, 6, 6, 4, flower.accent)
            px(7, 8, 2, 2, flower.petal)
        case .star:
            px(7, 2, 2, 8, flower.petal)
            px(3, 5, 10, 2, flower.petal)
            px(5, 3, 2, 2, flower.accent)
            px(9, 3, 2, 2, flower.accent)
            px(5, 7, 2, 2, flower.accent)
            px(9, 7, 2, 2, flower.accent)
            px(7, 5, 2, 2, flower.center)
        case .pansy:
            px(4, 3, 8, 3, flower.petal)
            px(5, 6, 6, 4, flower.accent)
            px(7, 6, 2, 2, flower.center)
        case .tulip:
            px(5, 3, 6, 6, flower.petal)
            px(4, 5, 2, 4, flower.accent)
            px(10, 5, 2, 4, flower.accent)
            px(7, 4, 2, 3, flower.center)
        case .dandelion:
            px(4, 3, 8, 8, flower.petal)
            px(6, 5, 4, 4, flower.center)
            px(3, 2, 2, 2, flower.accent)
            px(11, 2, 2, 2, flower.accent)
        case .poppy:
            px(4, 4, 8, 6, flower.petal)
            px(6, 6, 4, 3, flower.center)
            px(3, 5, 2, 3, flower.accent)
        case .clover:
            px(4, 4, 3, 3, flower.petal)
            px(9, 4, 3, 3, flower.petal)
            px(6, 7, 3, 3, flower.accent)
            px(7, 5, 2, 2, flower.center)
        case .mum:
            px(3, 4, 10, 2, flower.petal)
            px(5, 2, 6, 6, flower.accent)
            px(4, 6, 8, 3, flower.petal)
            px(7, 5, 2, 2, flower.center)
        case .lotus:
            px(6, 2, 4, 7, flower.petal)
            px(3, 5, 4, 4, flower.accent)
            px(9, 5, 4, 4, flower.accent)
            px(7, 6, 2, 2, flower.center)
        case .hydrangea:
            px(4, 3, 3, 3, flower.petal)
            px(8, 3, 3, 3, flower.accent)
            px(6, 6, 3, 3, flower.petal)
            px(9, 6, 3, 3, flower.center)
        case .iris:
            px(7, 2, 2, 7, flower.petal)
            px(4, 5, 3, 4, flower.accent)
            px(9, 5, 3, 4, flower.accent)
            px(7, 6, 2, 2, flower.center)
        case .forgetmenot:
            px(5, 4, 6, 5, flower.petal)
            px(7, 5, 2, 2, flower.center)
            px(3, 6, 2, 2, flower.accent)
            px(11, 6, 2, 2, flower.accent)
        }
    }
}
