import SwiftUI

enum LibraryInk {
    static let night = Color(red: 0.09, green: 0.07, blue: 0.15)
    static let lilac = Color(red: 0.84, green: 0.73, blue: 1)
}

extension Book {
    var ink: Color {
        switch id {
        case "leo-ztd": return .mint
        case "leo-contentment": return Color(red: 1, green: 0.72, blue: 0.77)
        default: return LibraryInk.lilac
        }
    }
}

// Three original pixel illustrations drawn in a 32 × 44 grid like the hero.
struct LibraryCover: View {
    let book: Book
    var width: CGFloat = 98

    private var sprite: [String] {
        switch book.id {
        case "leo-ztd":
            return [
                ".....yy.....", "..y......y..", "....yyyy....", "...yyyyyy...",
                ".y.yyyyyy.y.", "...yyyyyy...", "....yyyy....", "............",
                ".........aaa", "......aaaaaa", "...aaaaaaaaa", "aaaaaaaaaaaa"
            ]
        case "leo-contentment":
            return [
                ".....aa.....", "....aaaa....", "..a.aaaa.a..", ".aaaayyaaaa.",
                ".aaayyyyaaa.", "..aaayyaaa..", "....aaaa....", ".....gg.....",
                "..gg.gg.gg..", "..gggggggg..", "....gggg....", ".....gg....."
            ]
        default:
            return [
                ".....a......", "....aaa.....", "...aaaaa....", "..aaaaayy...",
                "...aaayy....", "....ayy.....", ".....y......", "......w.....",
                ".....w......", "...ww.......", "..w.........", "...ww......."
            ]
        }
    }

    var body: some View {
        ZStack(alignment: .top) {
            Canvas { context, size in
                context.scaleBy(x: size.width / 32, y: size.height / 44)
                func block(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ color: Color) {
                    let rect = CGRect(x: CGFloat(x), y: CGFloat(y), width: CGFloat(w), height: CGFloat(h))
                    context.fill(Path(rect), with: .color(color))
                }
                block(0, 0, 32, 44, LibraryInk.night)
                block(0, 0, 32, 44, book.ink.opacity(0.15))
                block(0, 0, 2, 44, book.ink.opacity(0.6))
                block(3, 2, 28, 1, book.ink)
                block(3, 41, 28, 1, book.ink)
                for (x, y) in [(6, 21), (25, 25), (8, 31), (13, 19), (28, 19), (26, 33)] {
                    block(x, y, 1, 1, .white)
                }
                for (y, row) in sprite.enumerated() {
                    for (x, token) in row.enumerated() where token != "." {
                        let color: Color
                        switch token {
                        case "y": color = .yellow
                        case "g": color = .mint
                        case "w": color = .white
                        default: color = book.ink
                        }
                        block(x + 11, y + 22, 1, 1, color)
                    }
                }
                for col in 3...30 {
                    let rise = (col * 7 + col / 3) % 4
                    block(col, 39 - rise, 1, rise + 1, book.ink.opacity(0.45))
                }
            }
            Text(book.title.uppercased())
                .font(.custom("VT323", fixedSize: width * 0.18))
                .lineLimit(3).minimumScaleFactor(0.68)
                .multilineTextAlignment(.center).foregroundStyle(book.ink)
                .frame(width: width * 0.8, height: width * 0.46)
                .padding(.leading, width * 0.06).padding(.top, width * 0.1)
        }
        .frame(width: width, height: width * 44 / 32)
        .overlay(Rectangle().stroke(book.ink.opacity(0.8), lineWidth: 1))
        .accessibilityHidden(true)
    }
}

struct MiniReadingList: View {
    var category: Mission.Category? = nil

    var body: some View {
        List {
            Section {
                ForEach(MiniSelection.options(category: category?.readingTag)) { pick in
                    NavigationLink {
                        MiniReadingView(pick: pick)
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(pick.reading.title).font(.headline)
                            Text(pick.reading.mission).font(.subheadline).foregroundStyle(.secondary)
                            Text(pick.book.title).font(.caption).italic()
                        }.padding(.vertical, 6)
                    }
                }
            } footer: {
                Text("Lecturas opcionales de un minuto. No cambian tus misiones ni tus XP.")
            }
        }
        .navigationTitle(category?.rawValue ?? "Leer con Mini")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct MiniReadingView: View {
    let pick: MiniSelection

    var body: some View {
        let note = pick.reading
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Label(note.mission, systemImage: "leaf.fill")
                    .font(.subheadline.bold()).foregroundStyle(pick.book.ink)
                Text(note.title).font(.title.bold())
                Text("Relato de Mini · Bloom Your Body").font(.caption).foregroundStyle(.secondary)
                Text(verbatim: note.story).font(.system(.body, design: .serif)).lineSpacing(6)
                Text(note.practice).font(.headline).foregroundStyle(pick.book.ink)
                    .padding().frame(maxWidth: .infinity, alignment: .leading)
                    .background(pick.book.ink.opacity(0.10))
                Divider()
                Text("Del libro").font(.custom("VT323", size: 28))
                Text("«\(note.translation)»").italic()
                Text("\(pick.book.author) · \(pick.book.title) · pág. \(note.excerptPage)\nTraducción propia de Bloom del fragmento original en inglés.")
                    .font(.footnote).foregroundStyle(.secondary)
                NavigationLink {
                    BookReader(book: pick.book, jump: pick.chapter.page)
                } label: {
                    Label("Consultar «\(pick.chapter.title)» · pág. \(pick.chapter.page)", systemImage: "book")
                }.buttonStyle(.bordered)
                Text("PDF en inglés. La primera apertura requiere internet. Consultarlo conserva tu marcador.")
                    .font(.footnote).foregroundStyle(.secondary)
                if let edition = pick.book.edition {
                    NavigationLink("Índice, original y créditos") {
                        BookDetails(book: pick.book, edition: edition)
                    }
                }
            }
            .frame(maxWidth: 630, alignment: .leading).padding(22)
        }
        .background(LibraryInk.night.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .tint(pick.book.ink)
        .navigationTitle("Leer con Mini").navigationBarTitleDisplayMode(.inline)
    }
}

struct BookDetails: View {
    let book: Book
    let edition: BookEdition
    @State private var saved = false

    var body: some View {
        List {
            Section {
                HStack(spacing: 16) {
                    LibraryCover(book: book)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(book.title).font(.title2.bold())
                        Text(book.author)
                        Text("Inglés · \(edition.pages) páginas").font(.caption).foregroundStyle(.secondary)
                    }
                }
                Text(edition.summary)
                NavigationLink {
                    BookReader(book: book)
                } label: {
                    Label(saved ? "Leer sin conexión" : "Abrir y guardar el PDF", systemImage: saved ? "book" : "arrow.down.circle")
                }
            } footer: {
                Text("Las lecturas de Mini están disponibles sin internet. El libro completo está en inglés.")
            }
            Section("Un minuto con Mini · Español") {
                ForEach(MiniSelection.options(in: [book])) { pick in
                    NavigationLink {
                        MiniReadingView(pick: pick)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(pick.reading.title).font(.headline)
                            Text(pick.reading.mission).font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            Section {
                ForEach(edition.chapters) { chapter in
                    NavigationLink {
                        BookReader(book: book, jump: chapter.page)
                    } label: {
                        HStack {
                            Text(chapter.title)
                            Spacer()
                            Text("p. \(chapter.page)").font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                        }
                    }
                }
            } header: {
                Text("Capítulos del original")
            } footer: {
                Text("Títulos traducidos por Bloom. Puedes consultar un capítulo sin mover tu marcador.")
            }
            Section("Autoría y fuentes") {
                Text("Texto original de Leo Babauta. El autor permite compartir y adaptar sus ebooks. La portada de la ficha, los relatos de Mini y la traducción de títulos y fragmentos son de Bloom Your Body. No es una traducción íntegra ni una edición oficial en español.")
                if book.id == "leo-ztd" {
                    Text("Diseño del PDF original de Zen To Done por James Wondrack.")
                }
                Link("Página del libro en Zen Habits", destination: edition.source)
                Link("Permiso del autor · Uncopyright", destination: URL(string: "https://zenhabits.net/uncopyright/")!)
                Link("Declaración sobre traducciones y ZTD", destination: URL(string: "https://zenhabits.net/open-source-blogging-feel-free-to-steal-my-content/")!)
            }
        }
        .tint(book.ink)
        .preferredColorScheme(.dark)
        .navigationTitle(book.topic).navigationBarTitleDisplayMode(.inline)
        .onAppear { saved = FileManager.default.fileExists(atPath: book.download.path) }
    }
}
