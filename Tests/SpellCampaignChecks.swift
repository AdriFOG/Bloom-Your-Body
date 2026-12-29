import CoreGraphics
import Foundation

@main
struct SpellCampaignChecks {
    @MainActor
    static func main() throws {
        let root = URL(fileURLWithPath: "BloomYourBody/Resources", isDirectory: true)
        let books = Book.decode(try Data(contentsOf: root.appendingPathComponent("library.json")))!
        let data = try Data(contentsOf: root.appendingPathComponent("spell-pages.json"))
        let campaign = SpellCampaign.decode(data, books: books)!
        let book = campaign.book
        precondition(SpellCampaign.decode(data, books: []) == nil)
        let damaged = String(decoding: data, as: UTF8.self).replacingOccurrences(of: "\"answer\": 1", with: "\"answer\": 9")
        precondition(SpellCampaign.decode(Data(damaged.utf8), books: books) == nil)

        let suite = "Bloom-spell-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(71, forKey: book.bookmark)
        defaults.set(book.url.absoluteString, forKey: book.sourceKey)
        defaults.set("leo-skill", forKey: "library.last")
        let calendar = Calendar.current
        var time = calendar.date(from: DateComponents(year: 2026, month: 12, day: 31, hour: 23, minute: 59))!
        func open() -> MissionStore { MissionStore(defaults: defaults) { time } }
        var store = open()
        store.toggleMission(store.missions[0])
        let previous = store.missions
        let key = "bloom_progress_v1"
        var old = try JSONSerialization.jsonObject(with: defaults.data(forKey: key)!) as! [String: Any]
        old.removeValue(forKey: "spell")
        defaults.set(try JSONSerialization.data(withJSONObject: old), forKey: key)
        store = open()
        precondition(store.totalXP == 10 && store.missions == previous)
        func current() -> SpellPage { campaign.current(store.spell, today: store.spellDay)! }
        var page = current()
        @discardableResult
        func act(_ action: SpellAction) -> Bool {
            store.play(action, page: page, in: campaign, expecting: store.progress(for: page))
        }
        func restore() {
            let saved = store.spell
            let xp = store.totalXP
            store = open()
            precondition(store.spell == saved && store.totalXP == xp)
        }
        precondition(page.number == 44 && !act(.answer(page.answer)))
        precondition(act(.postpone))
        restore()
        precondition(store.spell.postponed == store.spellDay && store.spell.hearts == 3)
        precondition(!act(.trace(.ignored)) && !act(.trace(.advance(99))))
        // Trace the first passage through the same engine and store as WordCanvas.
        var engine = ReadingSpellEngine()
        for i in page.ranges[0] {
            let result = engine.move(to: CGPoint(x: 5, y: 5),
                                     frames: [i: CGRect(x: 0, y: 0, width: 50, height: 22)],
                                     nextWord: store.spell.offset, now: Double(i), speed: .normal)
            precondition(act(.trace(result)))
            engine.lift()
        }
        let checkpoint = page.ranges[1].lowerBound
        precondition(store.spell.offset == checkpoint && store.spell.postponed == 0)
        for fault in 1...3 {
            engine = ReadingSpellEngine()
            for i in 0...10 {
                let offset = store.spell.offset
                let result = engine.move(to: CGPoint(x: 2, y: 2),
                                         frames: [offset: CGRect(x: 0, y: 0, width: 20, height: 22)],
                                         nextWord: offset, now: Double(i)/1000, speed: .normal)
                precondition(act(.trace(result)))
                if i == 2 { restore() }
            }
            precondition(!act(.readPassage) && !act(.trace(.tooFast)))
            restore()
            precondition(store.spell.offset == checkpoint && store.spell.faults == fault)
            precondition(store.spell.hearts == 3 - fault && act(.retry))
            precondition(store.spell.hearts == (fault == 3 ? 3 : 3 - fault))
        }
        precondition(store.missions == previous && store.totalXP == 10)
        print("PASS old v1 snapshot, postpone, actual trace, persisted damage, checkpoint and retry")
        for (day, correct) in [1, 2, 0, 1, 2].enumerated() {
            page = current()
            precondition(page.number == 44 + day && page.answer == correct)
            if day > 0 {
                precondition(store.progress(for: page).offset == 0)
                precondition(act(.readPassage))
            }
            while store.spell.offset < page.words.count { precondition(act(.readPassage)) }
            precondition(!act(.readPassage))
            restore()
            let hearts = store.spell.hearts
            precondition(act(.answer((correct + 1) % 3)) && store.spell.reviewing)
            restore()
            precondition(store.spell.offset == page.words.count && store.spell.misses == 1)
            precondition(store.spell.hearts == hearts && store.totalXP == 10 + day * 30)
            precondition(!act(.answer(correct)) && act(.returnToQuestion))
            let stale = store.spell
            precondition(act(.answer(correct)))
            precondition(!store.play(.answer(correct), page: page, in: campaign, expecting: stale))
            restore()
            precondition(!act(.answer(correct)) && !act(.postpone) && !act(.readPassage))
            precondition(store.totalXP == 40 + day * 30 && current().id == page.id)
            let today = time
            time = today.addingTimeInterval(-86400)
            restore()
            precondition(!act(.answer(correct)) && current().id == page.id)
            time = day == 0 ? today.addingTimeInterval(60) : calendar.date(byAdding: .day, value: 3, to: today)!
            store.checkAndResetIfNewDay()
            precondition(!act(.answer(correct)))
        }
        restore()
        precondition(store.spell.victories.count == 5 && store.totalXP == 160)
        precondition(current().number == 48 && !act(.readPassage))
        precondition(book.initialPage(defaults: defaults, jump: 49, count: 111) == 49)
        precondition(book.initialPage(defaults: defaults, jump: nil, count: 111) == 71)
        precondition(defaults.string(forKey: "library.last") == "leo-skill")
        print("PASS editorial answers, accessibility, reread, duplicate XP, midnight, rollback, skipped days, finite deck, bookmarks")

        let zone = TimeZone(identifier: "America/New_York")!
        let date = ISO8601DateFormatter().date(from: "2026-03-08T04:59:00Z")!
        precondition(SpellProgress.dayKey(date, zone: zone) == 20260307)
        precondition(SpellProgress.dayKey(date.addingTimeInterval(60), zone: zone) == 20260308)
        precondition(SpellProgress.dayKey(date.addingTimeInterval(23*3600 + 60), zone: zone) == 20260309)
        precondition(SpellProgress.dayKey(date, zone: TimeZone(secondsFromGMT: 0)!) == 20260308)
        print("PASS local time zone and 23-hour day")

        defaults.removePersistentDomain(forName: suite)
        store = open()
        page = current()
        precondition(act(.readPassage))
        time = time.addingTimeInterval(86400)
        restore()
        precondition(current().number == 44 && store.spell.offset == page.ranges[0].count)
        while store.spell.offset < page.words.count { precondition(act(.readPassage)) }
        precondition(act(.answer(page.answer)))
        let wonAt = time
        time = wonAt.addingTimeInterval(86400)
        store.checkAndResetIfNewDay()
        page = current()
        precondition(page.number == 45 && act(.readPassage))
        let partial = store.spell
        time = wonAt
        precondition(!act(.readPassage) && store.spell == partial)
        time = wonAt.addingTimeInterval(86400)
        store.checkAndResetIfNewDay()
        precondition(current().id == page.id && store.spell == partial && store.totalXP == 30)
        print("PASS unfinished night, rollback with an active second page, and recovery")
    }
}
