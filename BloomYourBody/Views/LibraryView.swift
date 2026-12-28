import SwiftUI
import PDFKit

private struct Book: Codable, Identifiable {
    let id, topic, title, author: String
    let start: Int
    let url: URL

    var bookmark: String { "library.page." + id }

    static let catalog = URL(string: "https://raw.githubusercontent.com/AdriFOG/Bloom-Your-Body/refs/heads/feature/biblioteca/BloomYourBody/Resources/library.json")!

    static func decode(_ data: Data?) -> [Book]? {
        guard let data, data.count <= 512_000,
              let items = try? JSONDecoder().decode([Book].self, from: data),
              !items.isEmpty, Set(items.map(\.id)).count == items.count,
              items.allSatisfy({ book in
                  book.url.scheme == "https" && book.url.host != nil &&
                  book.id.range(of: "^[A-Za-z0-9_-]{1,64}$", options: .regularExpression) != nil &&
                  !book.title.isEmpty && book.start > 0
              }) else { return nil }
        return items
    }

    static var local: [Book] {
        if let saved = decode(UserDefaults.standard.data(forKey: "library.catalog")) { return saved }
        guard let file = Bundle.main.url(forResource: "library", withExtension: "json") else { return [] }
        return decode(try? Data(contentsOf: file)) ?? []
    }
}

struct LibraryView: View {
    @State private var books = Book.local
    @State private var offline = false
    @AppStorage("library.last") private var last = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let current = books.first(where: { $0.id == last }) {
                    card(current, tag: "Continuar leyendo", color: .yellow)
                }
                if !books.isEmpty {
                    let day = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1
                    let pick = books[(day - 1) % books.count]
                    if pick.id != last {
                        card(pick, tag: "Lectura del día", color: .mint)
                    }
                }
                Text("Colección").font(.custom("VT323", size: 32))
                Text("Abre cada guía con internet la primera vez. Bloom guarda una copia temporal en tu iPhone.")
                    .font(.footnote).foregroundStyle(.white.opacity(0.8))
                if offline {
                    Label("Catálogo local · Desliza hacia abajo para actualizar.", systemImage: "wifi.slash")
                        .font(.footnote)
                }
                ForEach(books) { book in
                    card(book, tag: book.topic, color: Color(red: 0.84, green: 0.73, blue: 1))
                }
            }.padding()
        }
        .background(Color(red: 0.09, green: 0.07, blue: 0.15).ignoresSafeArea())
        .foregroundStyle(.white)
        .navigationTitle("Biblioteca")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .task { await refresh() }
        .refreshable { await refresh() }
    }

    private func card(_ book: Book, tag: String, color: Color) -> some View {
        NavigationLink {
            BookReader(book: book)
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "book.closed.fill")
                    .font(.title2).foregroundStyle(color)
                VStack(alignment: .leading, spacing: 4) {
                    Text(tag).font(.custom("VT323", size: 22)).foregroundStyle(color)
                    Text(book.title).font(.headline).fixedSize(horizontal: false, vertical: true)
                    Text(book.author).font(.caption).foregroundStyle(.white.opacity(0.75))
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(color)
            }
            .padding().background(color.opacity(0.09))
            .overlay(Rectangle().stroke(color.opacity(0.5), lineWidth: 2))
        }.buttonStyle(.plain)
    }

    private func refresh() async {
        do {
            let (data, response) = try await URLSession.shared.data(for: URLRequest(url: Book.catalog, timeoutInterval: 12))
            guard (response as? HTTPURLResponse)?.statusCode == 200,
                  let updated = Book.decode(data) else { throw URLError(.badServerResponse) }
            try Task.checkCancellation()
            UserDefaults.standard.set(data, forKey: "library.catalog")
            books = updated
            offline = false
        } catch {
            if !Task.isCancelled { offline = true }
        }
    }
}

private struct BookReader: View {
    let book: Book
    @State private var document: PDFDocument?
    @State private var page = 1
    @State private var failed = false
    @State private var attempt = 0
    @AppStorage("library.last") private var last = ""

    var body: some View {
        VStack(spacing: 8) {
            if let document {
                PageView(document: document, number: page)
                if document.pageCount > 1 {
                    Slider(value: Binding(get: { Double(page) }, set: { move(Int($0.rounded())) }),
                           in: 1...Double(document.pageCount), step: 1)
                        .accessibilityLabel("Página").padding(.horizontal)
                }
                HStack {
                    Button("Anterior") { move(page - 1) }.disabled(page <= 1)
                    Spacer()
                    Text("\(page) / \(document.pageCount)").monospacedDigit()
                    Spacer()
                    Button("Siguiente") { move(page + 1) }.disabled(page >= document.pageCount)
                }
                .buttonStyle(.bordered).padding(.horizontal).padding(.bottom, 8)
            } else if failed {
                ContentUnavailableView {
                    Label("No se pudo abrir la guía", systemImage: "book.closed")
                } description: {
                    Text("Revisa tu conexión. Si continúa el problema, la fuente podría estar fuera de servicio.")
                } actions: {
                    Button("Reintentar") { failed = false; attempt += 1 }
                }
            } else {
                ProgressView("Abriendo guía…").frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .navigationTitle(book.title)
        .navigationBarTitleDisplayMode(.inline)
        .task(id: attempt) { await load() }
    }

    private func move(_ number: Int) {
        guard let document else { return }
        page = min(max(number, 1), document.pageCount)
        UserDefaults.standard.set(page, forKey: book.bookmark)
    }

    private func load() async {
        let cache = URL.cachesDirectory.appendingPathComponent("bloom-" + book.id + ".pdf")
        let defaults = UserDefaults.standard
        let source = "library.source." + book.id
        let sameSource = defaults.string(forKey: source) == book.url.absoluteString
        do {
            let pdf: PDFDocument
            if sameSource, let cached = PDFDocument(url: cache), !cached.isLocked, cached.pageCount > 0 {
                pdf = cached
            } else {
                let (file, response) = try await URLSession.shared.download(from: book.url)
                try Task.checkCancellation()
                guard (response as? HTTPURLResponse)?.statusCode == 200, response.url?.scheme == "https",
                      let downloaded = PDFDocument(url: file), !downloaded.isLocked,
                      downloaded.pageCount > 0 else { throw URLError(.cannotDecodeContentData) }
                try? FileManager.default.removeItem(at: cache)
                do {
                    try FileManager.default.copyItem(at: file, to: cache)
                    pdf = PDFDocument(url: cache) ?? downloaded
                    defaults.set(book.url.absoluteString, forKey: source)
                } catch {
                    pdf = downloaded
                    defaults.removeObject(forKey: source)
                }
            }
            let saved = defaults.integer(forKey: book.bookmark)
            document = pdf
            move(sameSource && saved > 0 ? saved : book.start)
            last = book.id
        } catch {
            if !Task.isCancelled { failed = true }
        }
    }
}

private struct PageView: UIViewRepresentable {
    let document: PDFDocument
    let number: Int

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.displayMode = .singlePage
        view.backgroundColor = .secondarySystemBackground
        view.document = document
        view.autoScales = true
        return view
    }

    func updateUIView(_ view: PDFView, context: Context) {
        if let target = document.page(at: number - 1), view.currentPage !== target {
            view.go(to: target)
            view.autoScales = true
        }
    }
}
