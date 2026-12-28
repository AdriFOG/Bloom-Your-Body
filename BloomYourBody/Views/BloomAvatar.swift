import SwiftUI

enum BloomStage: String {
    case seed = "Semilla"
    case sprout = "Brote"
    case bud = "Capullo"
    case flower = "Flor abierta"

    init(level: Int) {
        switch level {
        case ...1: self = .seed
        case 2...3: self = .sprout
        case 4...5: self = .bud
        default: self = .flower
        }
    }
}

struct BloomAvatar: View {
    let level: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var celebration = 0

    private var stage: BloomStage { BloomStage(level: level) }
    private let ink = Color(red: 0.11, green: 0.22, blue: 0.24)
    private let mint = Color(red: 0.35, green: 0.82, blue: 0.67)
    private let leaf = Color(red: 0.12, green: 0.56, blue: 0.36)

    var body: some View {
        ZStack {
            Circle().fill(.purple.opacity(0.09)).frame(width: 112)
            Ellipse().fill(ink.opacity(0.14)).frame(width: 76, height: 10).offset(y: 48)
            ZStack {
                creature.offset(y: 15)
                plant
            }
            .keyframeAnimator(initialValue: CGFloat.zero, trigger: celebration) { view, lift in
                view.scaleEffect(1 + 0.06 * lift).offset(y: -10 * lift)
            } keyframes: { _ in
                KeyframeTrack {
                    CubicKeyframe(1, duration: 0.18)
                    CubicKeyframe(-0.16, duration: 0.18)
                    CubicKeyframe(0, duration: 0.12)
                }
            }
        }
        .frame(width: 116, height: 124)
        .accessibilityHidden(true)
        .onChange(of: level) { old, new in
            if new > old && !reduceMotion { celebration += 1 }
        }
    }

    private var creature: some View {
        ZStack {
            ForEach([-1, 1], id: \.self) { side in
                Capsule().fill(leaf).frame(width: 22, height: 13)
                    .offset(x: CGFloat(side) * 19, y: 29)
                Ellipse().fill(mint).frame(width: 17, height: 26)
                    .rotationEffect(.degrees(-30 * Double(side)))
                    .offset(x: CGFloat(side) * 38, y: 10)
            }
            RoundedRectangle(cornerRadius: 31, style: .continuous)
                .fill(LinearGradient(colors: [Color(red: 0.78, green: 1, blue: 0.84), mint],
                                     startPoint: .top, endPoint: .bottom))
                .frame(width: 80, height: 62)
            ForEach([-1, 1], id: \.self) { side in
                Capsule().fill(ink).frame(width: 8, height: 12)
                    .overlay(Circle().fill(.white).frame(width: 3).offset(x: -1, y: -3))
                    .offset(x: CGFloat(side) * 15, y: -3)
                Ellipse().fill(.pink.opacity(0.45)).frame(width: 12, height: 6)
                    .offset(x: CGFloat(side) * 22, y: 6)
            }
            Path { path in
                path.move(to: CGPoint(x: 0, y: 0))
                path.addQuadCurve(to: CGPoint(x: 10, y: 0), control: CGPoint(x: 5, y: 8))
            }
            .stroke(ink, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
            .frame(width: 10, height: 5).offset(y: 5)
        }
    }

    @ViewBuilder private var plant: some View {
        if stage == .seed {
            Ellipse().fill(.brown.gradient).frame(width: 14, height: 19)
                .overlay(Capsule().fill(.white.opacity(0.55)).frame(width: 3, height: 8).offset(x: -3))
                .rotationEffect(.degrees(28)).offset(y: -23)
        } else {
            Capsule().fill(leaf).frame(width: 4, height: 24).offset(y: -26)
            ForEach([-1, 1], id: \.self) { side in
                Ellipse().fill(leaf.gradient).frame(width: 21, height: 10)
                    .rotationEffect(.degrees(-32 * Double(side)))
                    .offset(x: CGFloat(side) * 9, y: stage == .sprout ? -40 : -25)
            }
            if stage == .bud {
                Ellipse().fill(.pink.gradient).frame(width: 21, height: 27).offset(y: -42)
                Ellipse().fill(.white.opacity(0.4)).frame(width: 5, height: 11)
                    .rotationEffect(.degrees(22)).offset(x: -4, y: -45)
            } else if stage == .flower {
                ZStack {
                    ForEach(0..<8, id: \.self) { index in
                        Ellipse().fill(.pink.gradient).frame(width: 13, height: 21)
                            .offset(y: -11).rotationEffect(.degrees(45 * Double(index)))
                    }
                    Circle().fill(.yellow.gradient).frame(width: 17)
                }
                .offset(y: -39)
            }
        }
    }
}

#Preview("Etapas") {
    VStack {
        ForEach([1, 2, 4, 6], id: \.self) { level in
            BloomAvatar(level: level)
        }
    }
}
