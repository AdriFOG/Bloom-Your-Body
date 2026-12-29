import Foundation

@main
struct LibraryChecks {
    @MainActor
    static func main() async throws {
        // Run as a standalone executable with library.json beside it, never
        // inside an installed app or against a player's preferences.
        let suite = "BloomTests." + UUID().uuidString
        guard let defaults = UserDefaults(suiteName: suite) else { fatalError("test defaults unavailable") }
        defer { defaults.removePersistentDomain(forName: suite) }

        let books = Book.bundled
        precondition(books.count == 8)
        precondition(Book.local.map(\.id) == books.map(\.id))
        let editions = books.filter { $0.edition != nil }
        let guides = books.filter { $0.edition == nil }
        precondition(editions.map { $0.edition!.pages } == [83, 111, 76])
        precondition(editions.map { $0.edition!.chapters.count } == [17, 22, 21])
        precondition(guides.map(\.id) == ["habitos", "higiene", "estima", "dinero", "estres"])

        // Simulate an existing v1 catalog without the alternate URL or the ebooks.
        var old = guides
        old[4].alternate = nil
        let oldBytes = try JSONEncoder().encode(old)
        let upgraded = Book.merge(Book.decode(oldBytes)!, into: books)
        precondition(upgraded.map(\.id) == books.map(\.id))
        precondition(upgraded.last?.alternate?.host == "www.who.int")
        let attack = Book(id: books[0].id, topic: "X", title: "X", author: "X",
                          start: 1, url: guides[0].url, edition: nil)
        precondition(Book.merge([attack], into: books)[0].url == books[0].url)
        precondition(Book.decode(nil) == nil)
        let duplicated = try JSONEncoder().encode([books[0], books[0]])
        precondition(Book.decode(duplicated) == nil)
        let invalid = String(decoding: oldBytes, as: UTF8.self).replacingOccurrences(of: "https:", with: "http:")
        precondition(Book.decode(Data(invalid.utf8)) == nil)

        let tags = Set(["saludo", "cama", "orden", "manos", "cara", "fruta", "agua", "paseo", "ventana", "dientes"])
        let readings = MiniSelection.options()
        precondition(readings.count == tags.count && Set(readings.map(\.id)) == tags)
        for category in Mission.Category.allCases {
            let matches = MiniSelection.options(category: category.readingTag)
            precondition(matches.count == (category == .tareas ? 4 : 3))
            for pick in matches {
                precondition(MiniSelection.match(tag: pick.id)?.chapter.page == pick.chapter.page)
                precondition(pick.chapter.page <= pick.reading.excerptPage)
            }
        }
        precondition(MiniSelection.match(tag: "unknown") == nil)
        precondition(MiniSelection.options(category: "unknown").isEmpty)

        defaults.set("unchanged", forKey: "bloom_progress_v1")
        defaults.set(73, forKey: "bloom_total_xp")
        for book in books {
            let count = book.edition?.pages ?? max(book.start, 200)
            precondition(book.initialPage(defaults: defaults, jump: nil, count: count) == book.start)
            defaults.set(book.url.absoluteString, forKey: book.sourceKey)
            defaults.set(14, forKey: book.bookmark)
            precondition(book.initialPage(defaults: defaults, jump: nil, count: count) == 14)
            precondition(book.initialPage(defaults: defaults, jump: 3, count: count) == 3)
            precondition(defaults.integer(forKey: book.bookmark) == 14)
            precondition(book.initialPage(defaults: defaults, jump: 999, count: count) == count)
            precondition(book.initialPage(defaults: defaults, jump: -1, count: count) == 1)
            defaults.set("https://example.invalid/old.pdf", forKey: book.sourceKey)
            precondition(book.initialPage(defaults: defaults, jump: nil, count: count) == book.start)
            precondition(book.legacyCache.lastPathComponent == "bloom-\(book.id).pdf")
            precondition(book.download != book.legacyCache)
        }
        precondition(defaults.integer(forKey: "bloom_total_xp") == 73)
        precondition(defaults.string(forKey: "bloom_progress_v1") == "unchanged")
        try await checkStorage(books: books)
        print("OK: local catalog, migration, tags, invalid metadata, chapter jumps, bookmarks and storage")
    }

    @MainActor
    static func checkStorage(books: [Book]) async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let bad = dir.appendingPathComponent("response.html")
        try Data("<html>not a PDF</html>".utf8).write(to: bad)
        for book in books {
            let input = dir.appendingPathComponent("input.pdf")
            let content: Data
            if let source = ProcessInfo.processInfo.environment["BLOOM_PDF_DIR"] {
                let name = book.edition == nil ? book.id : String(book.id.dropFirst(4))
                let url = URL(fileURLWithPath: source).appendingPathComponent(name + ".pdf")
                content = try Data(contentsOf: url)
            } else {
                content = Data(("%PDF-test-" + book.id).utf8)
            }
            try content.write(to: input)
            func valid(_ file: URL) -> Data? {
                guard let data = try? Data(contentsOf: file), data == content else { return nil }
                return data
            }
            var requests: [URL] = []
            let (opened, saved) = try await LibraryFiles.open(book: book, sameSource: false,
                                                              directory: dir, validate: valid) { url in
                requests.append(url)
                return book.alternate != nil && url == book.url ? bad : input
            }
            precondition(opened == content && saved)
            precondition(requests == [book.url, book.alternate].compactMap { $0 })
            try FileManager.default.removeItem(at: input)
            let (offline, cached) = try await LibraryFiles.open(book: book, sameSource: true,
                                                                directory: dir, validate: valid) { _ in
                fatalError("Offline reading attempted network access")
            }
            precondition(cached && offline == content)
            if book.edition == nil {
                do {
                    _ = try await LibraryFiles.open(book: book, sameSource: false,
                                                    directory: dir, validate: valid) { _ in bad }
                    fatalError("Reused obsolete cache")
                } catch URLError.cannotDecodeContentData {}
                precondition(valid(dir.appendingPathComponent(book.fileName)) == content)
            }
        }
    }
}
