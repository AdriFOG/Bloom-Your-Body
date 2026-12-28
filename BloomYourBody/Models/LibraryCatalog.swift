import Foundation

struct MiniReading: Codable, Identifiable {
    let id, category, mission, title: String
    let excerptPage: Int
    let translation, story, practice: String
}

struct BookChapter: Codable, Identifiable {
    let title: String
    let page: Int
    let reading: MiniReading?
    var id: Int { page }
}

struct BookEdition: Codable {
    let source: URL
    let pages: Int
    let sha256, summary: String
    let chapters: [BookChapter]

    var isValid: Bool {
        guard source.scheme == "https", source.host == "zenhabits.net",
              !summary.isEmpty, pages > 0, chapters.count > 0,
              sha256.count == 64, sha256.utf8.allSatisfy({ (48...57).contains($0) || (97...102).contains($0) })
        else { return false }
        var previous = 0
        for (index, chapter) in chapters.enumerated() {
            guard !chapter.title.isEmpty, chapter.page > previous, chapter.page <= pages else { return false }
            previous = chapter.page
            if let note = chapter.reading {
                guard !note.id.isEmpty, !note.title.isEmpty, !note.mission.isEmpty,
                      !note.story.isEmpty, !note.translation.isEmpty, !note.practice.isEmpty,
                      ["salud", "higiene", "tareas"].contains(note.category),
                      (chapter.page...pages).contains(note.excerptPage),
                      index + 1 == chapters.count || note.excerptPage < chapters[index + 1].page
                else { return false }
            }
        }
        return true
    }
}

struct Book: Codable, Identifiable {
    let id, topic, title, author: String
    let start: Int
    let url: URL
    var alternate: URL?
    let edition: BookEdition?

    var bookmark: String { "library.page." + id }
    var sourceKey: String { "library.source." + id }
    var fileName: String { "bloom-" + id + ".pdf" }
    private func directory(_ kind: FileManager.SearchPathDirectory) -> URL {
        FileManager.default.urls(for: kind, in: .userDomainMask).first ?? FileManager.default.temporaryDirectory
    }
    var legacyCache: URL { directory(.cachesDirectory).appendingPathComponent(fileName) }
    var download: URL {
        directory(.applicationSupportDirectory).appendingPathComponent("BloomBooks", isDirectory: true)
            .appendingPathComponent(fileName)
    }

    func initialPage(defaults: UserDefaults, jump: Int?, count: Int) -> Int {
        let saved = defaults.integer(forKey: bookmark)
        let resume = defaults.string(forKey: sourceKey) == url.absoluteString && saved > 0
        return min(max(jump ?? (resume ? saved : start), 1), max(1, count))
    }

    static let catalog = URL(string: "https://raw.githubusercontent.com/AdriFOG/Bloom-Your-Body/refs/heads/feature/biblioteca/BloomYourBody/Resources/library.json")!

    static func decode(_ data: Data?) -> [Book]? {
        guard let data, data.count <= 512_000,
              let items = try? JSONDecoder().decode([Book].self, from: data),
              !items.isEmpty, Set(items.map(\.id)).count == items.count,
              items.allSatisfy({ book in
                  book.url.scheme == "https" && book.url.host != nil &&
                  book.url.user == nil && book.url.password == nil &&
                  (book.alternate == nil || book.alternate?.scheme == "https") &&
                  book.id.range(of: "^[A-Za-z0-9_-]{1,64}$", options: .regularExpression) != nil &&
                  !book.title.isEmpty && !book.topic.isEmpty && !book.author.isEmpty &&
                  book.start > 0 && book.edition?.isValid != false &&
                  book.start <= (book.edition?.pages ?? Int.max)
              }) else { return nil }
        let ids = items.flatMap { $0.edition?.chapters.compactMap { $0.reading?.id } ?? [] }
        return Set(ids).count == ids.count ? items : nil
    }

    static let bundled: [Book] = {
        guard let file = Bundle.main.url(forResource: "library", withExtension: "json") else { return [] }
        return decode(try? Data(contentsOf: file)) ?? []
    }()

    // A cached five-guide catalog must not hide the new books. Remote updates
    // cannot change verified editions, chapter destinations or Mini's texts.
    static func merge(_ incoming: [Book], into base: [Book]) -> [Book] {
        var result = base
        let hosts = Set(base.filter { $0.edition == nil }.compactMap { $0.url.host })
        for var guide in incoming where guide.edition == nil {
            guard let host = guide.url.host, hosts.contains(host), guide.url.port == nil else { continue }
            guide.alternate = nil
            if let index = result.firstIndex(where: { $0.id == guide.id }) {
                let existing = result[index]
                guard existing.edition == nil, existing.url.host == host else { continue }
                guide.alternate = existing.alternate
                result[index] = guide
            } else if !guide.id.hasPrefix("leo-") {
                result.append(guide)
            }
        }
        return result
    }

    static var local: [Book] {
        merge(decode(UserDefaults.standard.data(forKey: "library.catalog")) ?? [], into: bundled)
    }
}

struct MiniSelection: Identifiable {
    let book: Book
    let chapter: BookChapter
    let reading: MiniReading
    var id: String { reading.id }

    static func options(in books: [Book] = Book.bundled, category: String? = nil) -> [MiniSelection] {
        books.flatMap { book -> [MiniSelection] in
            guard let edition = book.edition else { return [] }
            return edition.chapters.compactMap { chapter in
                guard let reading = chapter.reading,
                      category == nil || category == reading.category else { return nil }
                return MiniSelection(book: book, chapter: chapter, reading: reading)
            }
        }
    }

    // A stable semantic tag can be passed by any mission provider. No UUID,
    // translated title, completion flag, XP or other state crosses this boundary.
    static func match(tag: String, in books: [Book] = Book.bundled) -> MiniSelection? {
        options(in: books).first { $0.id == tag }
    }
}

extension Mission.Category {
    var readingTag: String {
        switch self {
        case .salud: return "salud"
        case .higiene: return "higiene"
        case .tareas: return "tareas"
        }
    }
}

// Keep the storage and fallback path testable without UIKit. Validation is
// provided by PDFKit on iPhone. Only validated files reach the cache.
@MainActor
enum LibraryFiles {
    static func open<Document>(book: Book, sameSource: Bool, directory: URL? = nil,
                               validate: (URL) -> Document?,
                               fetch: (URL) async throws -> URL) async throws -> (Document, Bool) {
        let legacy = directory?.appendingPathComponent(book.fileName) ?? book.legacyCache
        let durable = directory?.appendingPathComponent("BloomBooks").appendingPathComponent(book.fileName)
            ?? book.download
        let cache = book.edition == nil ? legacy : durable
        try Task.checkCancellation()
        if (sameSource || book.edition != nil), let document = validate(cache) {
            return (document, true)
        }
        if book.edition != nil, sameSource, let existing = validate(legacy) {
            try? save(legacy, to: cache, book: book)
            return (existing, true)
        }
        for url in [book.url, book.alternate].compactMap({ $0 }) {
            do {
                let file = try await fetch(url)
                try Task.checkCancellation()
                guard let document = validate(file) else { continue }
                do {
                    try save(file, to: cache, book: book)
                    guard let stored = validate(cache) else { return (document, false) }
                    return (stored, true)
                } catch {
                    return (document, false)
                }
            } catch {
                try Task.checkCancellation()
            }
        }
        throw URLError(.cannotDecodeContentData)
    }

    private static func save(_ file: URL, to cache: URL, book: Book) throws {
        let manager = FileManager.default
        if book.edition != nil {
            var directory = cache.deletingLastPathComponent()
            try manager.createDirectory(at: directory, withIntermediateDirectories: true)
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try directory.setResourceValues(values)
            let data = try Data(contentsOf: file, options: .mappedIfSafe)
            try data.write(to: cache, options: [.atomic, .completeFileProtection])
        } else {
            let staged = cache.deletingLastPathComponent().appendingPathComponent(UUID().uuidString)
            defer { try? manager.removeItem(at: staged) }
            try manager.copyItem(at: file, to: staged)
            if manager.fileExists(atPath: cache.path) {
                _ = try manager.replaceItemAt(cache, withItemAt: staged)
            } else {
                try manager.moveItem(at: staged, to: cache)
            }
        }
    }
}
