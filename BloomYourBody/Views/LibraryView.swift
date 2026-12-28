import SwiftUI
import PDFKit
import CryptoKit

private enum LibraryNetwork {
    static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpCookieStorage = nil
        configuration.urlCache = nil
        configuration.urlCredentialStorage = nil
        return URLSession(configuration: configuration)
    }()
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
                let picks = MiniSelection.options(in: books)
                if !picks.isEmpty {
                    let day = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1
                    let pick = picks[(day - 1) % picks.count]
                    NavigationLink {
                        MiniReadingView(pick: pick)
                    } label: {
                        VStack(alignment: .leading, spacing: 7) {
                            Label("Lectura del día · 1 min", systemImage: "sparkles")
                                .font(.custom("VT323", size: 23)).foregroundStyle(.mint)
                            Text(pick.reading.title).font(.title2.bold())
                            Text(pick.reading.mission).font(.subheadline)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading).padding()
                        .background(Color.mint.opacity(0.1))
                        .overlay(Rectangle().stroke(Color.mint.opacity(0.6), lineWidth: 2))
                    }.buttonStyle(.plain)
                    NavigationLink {
                        MiniReadingList()
                    } label: {
                        Label("Todas las lecturas de Mini", systemImage: "list.bullet")
                    }.foregroundStyle(.mint)
                }
                Text("Libros de Leo Babauta").font(.custom("VT323", size: 32))
                Text("Libros completos en inglés. Los relatos de Mini y los fragmentos traducidos al español funcionan sin conexión.")
                    .font(.footnote).foregroundStyle(.white.opacity(0.8))
                ForEach(books.filter { $0.edition != nil }) { book in
                    if let edition = book.edition {
                        NavigationLink {
                            BookDetails(book: book, edition: edition)
                        } label: {
                            HStack(spacing: 14) {
                                LibraryCover(book: book)
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(book.topic).font(.custom("VT323", size: 21)).foregroundStyle(book.ink)
                                    Text(book.title).font(.headline)
                                    Text(edition.summary).font(.footnote).foregroundStyle(.white.opacity(0.85))
                                    Text("\(edition.pages) páginas · \(edition.chapters.count) capítulos")
                                        .font(.caption).foregroundStyle(book.ink)
                                }
                                Spacer(minLength: 0)
                            }
                            .multilineTextAlignment(.leading).padding(12)
                            .background(book.ink.opacity(0.08))
                            .overlay(Rectangle().stroke(book.ink.opacity(0.45), lineWidth: 1))
                        }.buttonStyle(.plain)
                    }
                }
                Text("Recursos complementarios").font(.custom("VT323", size: 30))
                Text("Guías oficiales en español. Se guardan temporalmente al abrirlas. Estas lecturas no sustituyen la atención profesional.")
                    .font(.footnote).foregroundStyle(.white.opacity(0.8))
                if offline {
                    Label("Catálogo local · Desliza hacia abajo para actualizar.", systemImage: "wifi.slash")
                        .font(.footnote)
                }
                ForEach(books.filter { $0.edition == nil }) { book in
                    card(book, tag: book.topic, color: LibraryInk.lilac)
                }
            }.padding()
        }
        .background(LibraryInk.night.ignoresSafeArea())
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
            let (data, response) = try await LibraryNetwork.session.data(for: URLRequest(url: Book.catalog, timeoutInterval: 12))
            guard (response as? HTTPURLResponse)?.statusCode == 200,
                  let updated = Book.decode(data) else { throw URLError(.badServerResponse) }
            try Task.checkCancellation()
            UserDefaults.standard.set(data, forKey: "library.catalog")
            books = Book.merge(updated, into: Book.bundled)
            offline = false
        } catch {
            if !Task.isCancelled { offline = true }
        }
    }
}

struct BookReader: View {
    let book: Book
    var jump: Int? = nil
    @State private var temporaryOnly = false
    @State private var document: PDFDocument?
    @State private var page = 1
    @State private var failed = false
    @State private var attempt = 0
    @AppStorage("library.last") private var last = ""

    var body: some View {
        VStack(spacing: 8) {
            if let document {
                if jump != nil {
                    Label("Consulta · Se conserva tu marcador", systemImage: "bookmark")
                        .font(.caption).foregroundStyle(.secondary)
                }
                if temporaryOnly {
                    Text("No se pudo guardar una copia sin conexión.").font(.caption)
                }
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
                    Label("No se pudo abrir el PDF", systemImage: "book.closed")
                } description: {
                    Text("Revisa tu conexión. Si la fuente cambió de edición, Bloom necesita verificarla antes de abrirla.")
                } actions: {
                    Button("Reintentar") { failed = false; attempt += 1 }
                }
            } else {
                ProgressView("Abriendo PDF…").frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .navigationTitle(book.title)
        .navigationBarTitleDisplayMode(.inline)
        .task(id: attempt) { await load() }
    }

    private func move(_ number: Int) {
        guard let document else { return }
        page = min(max(number, 1), document.pageCount)
        if jump == nil { UserDefaults.standard.set(page, forKey: book.bookmark) }
    }

    private func validated(_ file: URL) -> PDFDocument? {
        // Some official repositories return an HTML landing page with HTTP 200.
        guard let handle = try? FileHandle(forReadingFrom: file) else { return nil }
        defer { try? handle.close() }
        guard (try? handle.read(upToCount: 5)) == Data("%PDF-".utf8) else { return nil }
        if let edition = book.edition {
            guard let size = try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize,
                  size > 0, size <= 5_000_000,
                  let data = try? Data(contentsOf: file, options: .mappedIfSafe),
                  SHA256.hash(data: data).map({ String(format: "%02x", $0) }).joined() == edition.sha256
            else { return nil }
        }
        guard let pdf = PDFDocument(url: file), !pdf.isLocked, pdf.pageCount > 0,
              book.edition.map({ $0.pages == pdf.pageCount }) ?? true else { return nil }
        return pdf
    }

    private func load() async {
        let defaults = UserDefaults.standard
        let sameSource = defaults.string(forKey: book.sourceKey) == book.url.absoluteString
        do {
            let (pdf, savedCopy) = try await LibraryFiles.open(
                book: book, sameSource: sameSource, validate: validated
            ) { url in
                let (file, response) = try await LibraryNetwork.session.download(from: url)
                guard (response as? HTTPURLResponse)?.statusCode == 200,
                      response.url?.scheme == "https" else { throw URLError(.badServerResponse) }
                return file
            }
            try Task.checkCancellation()
            temporaryOnly = !savedCopy
            let target = book.initialPage(defaults: defaults, jump: jump, count: pdf.pageCount)
            if savedCopy {
                defaults.set(book.url.absoluteString, forKey: book.sourceKey)
            } else if !sameSource {
                defaults.removeObject(forKey: book.sourceKey)
            }
            document = pdf
            move(target)
            if jump == nil { last = book.id }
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
