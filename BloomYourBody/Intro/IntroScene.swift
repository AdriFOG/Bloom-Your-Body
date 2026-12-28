import SwiftUI

struct IntroSceneState {
    var now: Double
    var flash: Double
    var beam: Double
    var talk: Int
    var yesAt: Double?
    var noAt: Double?
}

enum IntroScene {
    static let width = 180.0
    static let height = 300.0

    static func draw(context: inout GraphicsContext, size: CGSize, state: IntroSceneState) {
        let scale = max(size.width / width, size.height / height)
        let drawSize = CGSize(width: width * scale, height: height * scale)
        let origin = CGPoint(x: (size.width - drawSize.width) / 2, y: (size.height - drawSize.height) / 2)
        context.translateBy(x: origin.x, y: origin.y)
        context.scaleBy(x: scale, y: scale)

        var painter = PixelPainter(context: context)
        painter.draw(state)
        context = painter.context
    }
}

private struct PixelPainter {
    var context: GraphicsContext

    mutating func draw(_ state: IntroSceneState) {
        let now = state.now
        fill(0, 0, 180, 300, "#3b4050")

        let q: Double
        if let yesAt = state.yesAt {
            q = max(0, min(1, (now - yesAt) / 3000))
        } else {
            q = 0
        }

        if q > 0 {
            context.opacity = q
            fillGradientSky()
            fill(140, 22, 18, 18, "#fff3a0")
        }

        context.opacity = 1 - q
        for i in 0..<14 {
            var x = Double((i * 37 + Int(now / 200)) % 240 - 40)
            let y = Double(10 + i * 29 % 80)
            x += (x < 66 ? -1 : 1) * q * 220
            fill(x, y, 48, 12, "#555b6b")
            fill(x + 8, y - 6, 28, 8, "#666d7d")
        }

        context.opacity = q
        for i in 0..<4 {
            let x = Double((i * 61 + Int(now / 300)) % 230 - 40)
            let y = Double(30 + i * 23 % 60)
            fill(x, y, 32, 8, "#fff")
            fill(x + 7, y - 5, 17, 6, "#fff")
        }
        context.opacity = 1

        if q > 0 && q < 1 {
            context.opacity = 1 - q
            for (k, w) in [(1.0, 12.0), (0.75, 4.0), (0.5, 2.0)] {
                var path = Path()
                path.addArc(
                    center: CGPoint(x: 90, y: 40),
                    radius: q * 260 * k,
                    startAngle: .degrees(0),
                    endAngle: .degrees(360),
                    clockwise: false
                )
                context.stroke(path, with: .color(.white), lineWidth: w)
            }
            for i in 0..<16 {
                let n = Double(i) * 0.393 + q * 3
                fill(90 + cos(n) * q * 190, 40 + sin(n) * q * 190, 4, 4, "#ffd966")
            }
            context.opacity = 1
        }

        var beam = state.beam
        if beam > 0 {
            if beam < 1 { beam = min(1, beam) }
            let w = beam * 70
            context.opacity = 0.55
            fill(90 - w / 2, 0, w, 240, "#ffe9a8")
            context.opacity = 0.8
            fill(90 - w / 4, 0, w / 2, 240, "#fff8d6")
            context.opacity = 1
        }

        let towers: [(Double, Double, Double)] = [
            (30, 16, 150), (50, 14, 122), (68, 12, 140), (82, 18, 98),
            (104, 14, 132), (122, 16, 115), (140, 14, 155)
        ]
        for (x, w, y) in towers {
            fill(x, y, w, 225 - y, "#1f6b52")
            fill(x, y, 3, 225 - y, "#2f9470")
            fill(x, y - 7, 4, 7, "#1f6b52")
            fill(x + w - 5, y - 3, 5, 3, "#1f6b52")
            fill(x + w / 2, y + 9, 3, 6, "#0b2b22")
            let windowOn = (Int(now / 400) + Int(x)) % 5 != 0
            fill(x + w / 2 - 3, y + 28, 3, 6, windowOn ? "#0b2b22" : "#ff9b3d")
            for k in 0..<12 {
                fill(x + w / 2 + Double(k % 3), y + 40 + Double(k) * 3, 1, 3, "#0b2b22")
            }
            for k in 0..<5 {
                let p = (now / 60 + Double(k) * 14 + x).truncatingRemainder(dividingBy: 70)
                if Int(x) % 4 < 2 {
                    fill(x + w / 2 + sin(p / 9) * 5, y - p, 4, 3, "#2b2f3a")
                }
            }
        }

        let bursts: [(Double, Double, Double)] = [
            (36, 158, 0), (74, 132, 500), (111, 142, 950), (146, 162, 1300), (90, 108, 1700)
        ]
        for (x, y, o) in bursts {
            let t = (now + o).truncatingRemainder(dividingBy: 2200)
            if t < 550 {
                let r = 2 + t / 55
                for k in 0..<8 {
                    let a = Double(k) * 0.785
                    fill(x + cos(a) * r, y + sin(a) * r, 3, 3, t < 300 ? "#ff9b3d" : "#c0472f")
                }
                if t < 250 {
                    fill(x - 3, y - 3, 7, 7, "#ffd966")
                    fill(x - 1, y - 1, 3, 3, "#fff")
                } else {
                    fill(x - 3, y - 5 - t / 80, 6, 5, "#2b2f3a")
                }
            }
        }

        for i in 0..<22 {
            fill(Double(i) * 9 - 3, 214 + Double(i * 7 % 11), 11, 14, i % 2 == 1 ? "#245846" : "#1a4436")
        }
        fill(0, 225, 180, 75, "#0c1414")
        for (x, y) in [(2.0, 135.0), (20.0, 185.0), (160.0, 180.0), (178.0, 128.0)] {
            tree(x, y, 55, "#0a1010")
        }
        for i in 0..<13 {
            tree(Double(i) * 15, 238 + Double(i * 17 % 20), 22, "#0a1010")
        }

        if state.beam < 1 && state.yesAt == nil {
            for i in 0..<60 {
                fill(Double((i * 53 + Int(now / 9)) % 180), Double((i * 91 + Int(now / 2.5)) % 300), 1, 4, "#8d9bb5")
            }
        }

        if state.talk >= 0 {
            drawMini(now: now)
        }

        if state.flash > 0 {
            context.opacity = min(1, state.flash)
            fill(0, 0, 180, 300, "#fff")
            context.opacity = 1
        }

        if let noAt = state.noAt {
            let d = max(0, min(1, (now - noAt) / 2200))
            let inner = max(0, 200 * (1 - d) - 30)
            let outer = 200 * (1 - d) + 1
            let gradient = Gradient(stops: [
                .init(color: .black.opacity(0), location: 0),
                .init(color: .black, location: 1)
            ])
            context.fill(
                Path(CGRect(x: 0, y: 0, width: 180, height: 300)),
                with: .radialGradient(
                    gradient,
                    center: CGPoint(x: 90, y: 150),
                    startRadius: inner,
                    endRadius: outer
                )
            )
            context.opacity = d * d
            fill(0, 0, 180, 300, "#000")
            context.opacity = 1
        }
    }

    private mutating func fillGradientSky() {
        let gradient = Gradient(stops: [
            .init(color: Color(hex: "#2f8fe8"), location: 0),
            .init(color: Color(hex: "#bdeaff"), location: 1)
        ])
        context.fill(
            Path(CGRect(x: 0, y: 0, width: 180, height: 300)),
            with: .linearGradient(gradient, startPoint: CGPoint(x: 0, y: 0), endPoint: CGPoint(x: 0, y: 230))
        )
    }

    private mutating func drawMini(now: Double) {
        let y = 145 + sin(now / 300) * 5
        let f = sin(now / 90) * 2
        for s in [-1.0, 1.0] {
            ellipse(90 + s * 17, y + 9 - f * 2, 10, 11, "#e6d4ff")
            ellipse(90 + s * 18, y + 7 - f * 2, 6, 7, "#c9fbff")
            ellipse(90 + s * 13, y + 23 + f, 6, 7, "#ffd1ec")
        }
        ellipse(90, y + 10, 12, 18, "#e0679b")
        for d in 0..<16 {
            let w = 4 + Double(d) * 0.6
            fill(90 - w, y + 13 + Double(d), 2 * w + 1, 1, d > 12 ? "#8fe3b0" : "#3fbf7f")
        }
        for s in [-1.0, 1.0] {
            fill(86 + (s > 0 ? 7 : 0), y + 29, 2, 9, "#ffd9b8")
            fill(85 + (s > 0 ? 8 : 0), y + 37, 4, 2, "#e0679b")
            fill(90 + s * 6 - 1, y + 14, 2, 8, "#ffd9b8")
        }
        ellipse(90, y + 2, 11, 10, "#ffd9b8")
        ellipse(90, y - 6, 11, 5, "#e0679b")
        fill(79, y - 4, 4, 13, "#e0679b")
        fill(98, y - 4, 4, 13, "#e0679b")
        fill(83, y - 2, 8, 2, "#e0679b")
        for x in [85.0, 95.0] {
            if now.truncatingRemainder(dividingBy: 3000) < 150 {
                fill(x - 2, y + 4, 5, 1, "#3a1f4a")
            } else {
                ellipse(x, y + 4, 2, 3, "#3a1f4a")
                fill(x - 1, y + 2, 2, 2, "#fff")
            }
            fill(x - 2, y + 8, 4, 1, "#ff8fa3")
        }
        fill(89, y + 9, 3, 1, "#a0413c")
        for (dx, dy) in [(0.0, -3.0), (-3.0, 0.0), (3.0, 0.0), (0.0, 3.0)] {
            ellipse(99 + dx, y - 9 + dy, 2, 2, "#fff")
        }
        ellipse(99, y - 9, 1, 1, "#ffd966")
        for d in 0..<12 {
            fill(97 + Double(d), y + 21 - Double(d), 1, 2, "#c99a5b")
        }
        fill(108, y + 6, 3, 7, "#ffd966")
        fill(106, y + 8, 7, 3, "#ffd966")
        for k in 0..<6 {
            let a = now / 900 + Double(k)
            if (Int(now / 200) + k) % 3 != 0 {
                fill(90 + cos(a) * 36, y + 8 + sin(a) * 28, 2, 2, "#ffe9a8")
            }
        }
    }

    private mutating func tree(_ x: Double, _ y: Double, _ s: Int, _ color: String) {
        for i in 0..<s {
            fill(x - Double(i) / 2, y + Double(i), Double(i + 1), 1, color)
        }
        fill(x - 1, y + Double(s), 3, 10, color)
    }

    private mutating func ellipse(_ cx: Double, _ cy: Double, _ rx: Double, _ ry: Double, _ color: String) {
        var d = -ry
        while d <= ry {
            let w = (rx * sqrt(max(0, 1 - (d / (ry + 0.5)) * (d / (ry + 0.5))))).rounded()
            fill(cx - w, cy + d, 2 * w + 1, 1, color)
            d += 1
        }
    }

    private mutating func fill(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ color: String) {
        let rect = CGRect(x: x.rounded(.towardZero), y: y.rounded(.towardZero), width: w, height: h)
        context.fill(Path(rect), with: .color(Color(hex: color)))
    }
}

extension Color {
    init(hex: String) {
        let value = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        var int: UInt64 = 0
        Scanner(string: value).scanHexInt64(&int)
        self.init(
            red: Double((int >> 16) & 0xff) / 255,
            green: Double((int >> 8) & 0xff) / 255,
            blue: Double(int & 0xff) / 255
        )
    }
}
