import SwiftUI

struct HeroCreatorView: View {
    @EnvironmentObject var heroStore: HeroStore
    @State private var draft = Hero.empty
    @State private var message = "Mini: Elige tu aspecto y dime tu nombre."

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                Text("Crea tu héroe")
                    .font(.custom("VT323", size: 32))
                HeroSpriteView(hero: draft, level: 1, showBrooch: true)
                    .frame(width: 192, height: 256)

                optionRow("Piel", colors: Hero.skins, selected: draft.skin) { draft.skin = $0; persist() }
                optionRow("Peinado", labels: Hero.hairs, selected: draft.hair) { draft.hair = $0; persist() }
                optionRow("Color de pelo", colors: Hero.hairColors, selected: draft.hairColor) { draft.hairColor = $0; persist() }
                optionRow("Ojos", colors: Hero.eyeColors, selected: draft.eyes) { draft.eyes = $0; persist() }
                optionRow("Lentes", labels: Hero.glassesOptions, selected: draft.glasses) { draft.glasses = $0; persist() }
                optionRow("Ropa", labels: Hero.clothesOptions, selected: draft.clothes) { draft.clothes = $0; persist() }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Nombre")
                        .font(.custom("VT323", size: 22))
                    TextField("¿Cómo te llamas?", text: $draft.name)
                        .textFieldStyle(.roundedBorder)
                        .font(.custom("VT323", size: 22))
                        .onChange(of: draft.name) { _, value in
                            draft.name = String(value.prefix(16))
                            persist()
                        }
                }

                Button("Caer en Oz") {
                    persist()
                    if heroStore.saveCreated(name: draft.name) {
                        message = "Mini: ¡Bienvenido a Oz, \(draft.name.trimmingCharacters(in: .whitespacesAndNewlines))! El reino te espera."
                    } else {
                        message = "Mini: ¡Espera! Primero dime tu nombre."
                    }
                }
                .font(.custom("VT323", size: 24))
                .buttonStyle(.borderedProminent)
                .tint(Color(hex: "#1f7a55"))

                Text(message)
                    .font(.custom("VT323", size: 20))
                    .multilineTextAlignment(.center)
                    .frame(minHeight: 48)
            }
            .padding(16)
        }
        .background(Color(hex: "#e8f4ea").ignoresSafeArea())
        .onAppear {
            draft = heroStore.hero
        }
    }

    private func persist() {
        heroStore.updateDraft(draft)
    }

    private func optionRow(_ title: String, labels: [String], selected: Int, onPick: @escaping (Int) -> Void) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.custom("VT323", size: 22))
            FlexibleButtons(count: labels.count) { index in
                Button(labels[index]) { onPick(index) }
                    .font(.custom("VT323", size: 20))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .overlay(Rectangle().stroke(Color(hex: "#1f7a55"), lineWidth: selected == index ? 3 : 2))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func optionRow(_ title: String, colors: [String], selected: Int, onPick: @escaping (Int) -> Void) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.custom("VT323", size: 22))
            HStack(spacing: 6) {
                ForEach(colors.indices, id: \.self) { index in
                    Button {
                        onPick(index)
                    } label: {
                        Rectangle()
                            .fill(Color(hex: colors[index]))
                            .frame(width: 36, height: 36)
                            .overlay(Rectangle().stroke(Color(hex: "#14281f"), lineWidth: selected == index ? 3 : 1))
                    }
                    .accessibilityLabel("\(title) \(index + 1)")
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct FlexibleButtons<Content: View>: View {
    let count: Int
    let content: (Int) -> Content

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 88), spacing: 6)], alignment: .leading, spacing: 6) {
            ForEach(0..<count, id: \.self, content: content)
        }
    }
}
