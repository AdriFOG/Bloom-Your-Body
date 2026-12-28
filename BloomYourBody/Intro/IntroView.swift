import CoreText
import SwiftUI
import UIKit

struct IntroView: View {
    var onAccepted: () -> Void
    @StateObject private var intro = IntroController()

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Spacer()
                introButton(intro.muted ? "Sonido" : "Silenciar") {
                    intro.toggleMute()
                }
                introButton("Saltar") {
                    intro.skip()
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(minHeight: 40)

            TimelineView(.animation) { timeline in
                let now = timeline.date.timeIntervalSince1970 * 1000
                ZStack {
                    Canvas { context, size in
                        var context = context
                        IntroScene.draw(context: &context, size: size, state: intro.sceneState(now))
                    }
                    .scaleEffect(intro.shakeScale)
                    .offset(intro.shakeOffset)

                    if intro.showTitle {
                        IntroTitleView(startedAt: intro.titleStartedAt ?? timeline.date, now: timeline.date)
                            .padding(.horizontal, 12)
                            .offset(y: -40)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .onTapGesture {
                    intro.tapStage(now: timeline.date)
                }
                .onChange(of: timeline.date) { _, _ in
                    intro.tick()
                }
            }

            ZStack {
                if let prompt = intro.askPrompt {
                    VStack(spacing: 8) {
                        Text(prompt)
                            .font(pixelFont(25))
                            .multilineTextAlignment(.center)
                        HStack(spacing: 10) {
                            introButton("Sí, acepto") { intro.accept() }
                            introButton("Todavía no") { intro.refuse() }
                        }
                    }
                } else {
                    Text(intro.caption)
                        .font(pixelFont(25))
                        .multilineTextAlignment(.center)
                        .lineSpacing(1)
                }
            }
            .foregroundStyle(Color(hex: "#f4f1de"))
            .frame(maxWidth: .infinity)
            .frame(height: 130)
            .padding(.horizontal, 12)
        }
        .background(Color.black.ignoresSafeArea())
        .onAppear(perform: registerFont)
        .onChange(of: intro.finished) { _, finished in
            if finished { onAccepted() }
        }
        .statusBarHidden(true)
    }

    private func introButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(pixelFont(20))
                .foregroundStyle(Color(hex: "#f4f1de"))
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .overlay(
                    Rectangle()
                        .stroke(Color(hex: "#f4f1de"), lineWidth: 2)
                )
        }
        .buttonStyle(.plain)
    }

    private func pixelFont(_ size: CGFloat) -> Font {
        .custom("VT323", size: size)
    }

    private func registerFont() {
        guard let url = Bundle.main.url(forResource: "VT323-Regular", withExtension: "ttf") else { return }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }
}

private struct IntroTitleView: View {
    let startedAt: Date
    let now: Date

    private let words = "¡BIENVENIDO AL MUNDO DE OZ!".split(separator: " ").map(String.init)

    var body: some View {
        let elapsed = now.timeIntervalSince(startedAt)
        HStack(spacing: 10) {
            ForEach(Array(words.enumerated()), id: \.offset) { wordIndex, word in
                HStack(spacing: 0) {
                    ForEach(Array(word.enumerated()), id: \.offset) { charIndex, character in
                        IntroTitleLetter(
                            character: character,
                            elapsed: elapsed,
                            index: letterIndex(wordIndex: wordIndex, charIndex: charIndex)
                        )
                    }
                }
            }
        }
        .minimumScaleFactor(0.45)
        .lineLimit(1)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .padding(.top, 80)
    }

    private func letterIndex(wordIndex: Int, charIndex: Int) -> Int {
        words.prefix(wordIndex).reduce(0) { $0 + $1.count } + charIndex
    }
}

private struct IntroTitleLetter: View {
    let character: Character
    let elapsed: TimeInterval
    let index: Int

    var body: some View {
        let local = elapsed - Double(index) * 0.065
        let progress = max(0, min(1, local / 0.6))
        Text(String(character))
            .font(.custom("VT323", size: 42))
            .foregroundStyle(Color(hex: "#ffd966"))
            .shadow(color: .white.opacity(progress > 0 ? 0.9 : 0), radius: progress < 1 ? 16 : 4)
            .shadow(color: Color(hex: "#ffd966"), radius: 8)
            .shadow(color: .black, radius: 0, x: 3, y: 3)
            .opacity(local > 0 ? 1 : 0)
            .scaleEffect(local <= 0 ? 2.6 : 2.6 - 1.6 * progress)
            .offset(y: local <= 0 ? -8 : -8 * (1 - progress))
    }
}
