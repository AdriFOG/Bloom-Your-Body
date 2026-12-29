import Foundation

struct SpellPage: Decodable, Identifiable {
    let number: Int
    let passages: [String]
    let question: String
    let options: [String]
    let answer: Int
    let evidence: String

    var id: String { "leo-contentment:\(number)" }
    var text: String { passages.joined(separator: "\n\n") }
    var words: [String] { text.split(whereSeparator: \.isWhitespace).map(String.init) }

    // Persist a word offset, independent of screen width, orientation or font.
    var ranges: [Range<Int>] {
        var start = 0
        return passages.map {
            let end = start + $0.split(whereSeparator: \.isWhitespace).count
            defer { start = end }
            return start..<end
        }
    }
}

struct SpellCampaign {
    let book: Book
    let pages: [SpellPage]

    private struct Source: Decodable {
        let bookID, editionSHA256: String
        let pages: [SpellPage]
    }

    static let bundled: Self? = {
        guard let url = Bundle.main.url(forResource: "spell-pages", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return decode(data, books: Book.bundled)
    }()

    static func decode(_ data: Data, books: [Book]) -> Self? {
        guard let source = try? JSONDecoder().decode(Source.self, from: data),
              source.bookID == "leo-contentment",
              let book = books.first(where: { $0.id == source.bookID }),
              let edition = book.edition, edition.sha256 == source.editionSHA256,
              source.pages.map(\.number) == Array(44...48) else { return nil }
        for page in source.pages {
            guard page.number < edition.pages, !page.passages.isEmpty,
                  !page.ranges.contains(where: \.isEmpty), !page.question.isEmpty,
                  page.options.count == 3, Set(page.options).count == 3,
                  !page.options.contains(where: \.isEmpty), page.options.indices.contains(page.answer),
                  !page.evidence.isEmpty, page.text.contains(page.evidence) else { return nil }
        }
        return Self(book: book, pages: source.pages)
    }

    func current(_ state: SpellProgress, today: Int) -> SpellPage? {
        if state.lastVictory >= today || state.victories.count == pages.count {
            return pages.first { $0.id == state.victories.last }
        }
        return pages.first { !state.victories.contains($0.id) }
    }
}

enum SpellAction {
    case trace(ReadingSpellEngine.Result)
    case readPassage
    case retry
    case answer(Int)
    case review
    case returnToQuestion
    case postpone
}

extension MissionStore {
    func progress(for page: SpellPage) -> SpellProgress {
        guard spell.pageID != page.id else { return spell }
        return SpellProgress(victories: spell.victories, lastVictory: spell.lastVictory, pageID: page.id)
    }

    // Every entry point, including the accessible controls, uses this transition.
    // Only a positive trace rejected for speed can reach the damage branch.
    @discardableResult
    func play(_ action: SpellAction, page: SpellPage, in campaign: SpellCampaign,
              expecting snapshot: SpellProgress) -> Bool {
        checkAndResetIfNewDay()
        let today = spellDay
        guard spell.lastVictory < today, !spell.victories.contains(page.id),
              campaign.current(spell, today: today)?.id == page.id,
              progress(for: page) == snapshot else { return false }
        var next = snapshot
        next.postponed = 0
        let finished = next.offset == page.words.count
        switch action {
        case .postpone:
            next.postponed = today
        case .retry:
            guard next.failed else { return false }
            next.failed = false
            if next.hearts == 0 { next.hearts = 3 }
        case .review, .returnToQuestion:
            guard finished, !next.failed else { return false }
            if case .review = action { next.reviewing = true } else { next.reviewing = false }
        case .answer(let choice):
            guard finished, !next.failed, !next.reviewing, page.options.indices.contains(choice) else { return false }
            if choice == page.answer {
                return recordSpell(next, winning: page.id)
            }
            next.misses += 1
            next.reviewing = true
        case .trace, .readPassage:
            guard !next.failed, let range = page.ranges.first(where: { $0.contains(next.offset) })
            else { return false }
            if case .trace(let result) = action {
                switch result {
                case .ignored: return false
                case .advance(let count):
                    guard (1...3).contains(count), next.offset + count <= range.upperBound else { return false }
                    next.offset += count
                case .tooFast:
                    next.offset = range.lowerBound
                    next.hearts = max(0, next.hearts - 1)
                    next.faults += 1
                    next.failed = true
                }
            } else {
                next.offset = range.upperBound
            }
        }
        return recordSpell(next)
    }
}
