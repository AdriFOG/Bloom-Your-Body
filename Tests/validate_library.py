"""Offline catalog and entry-point guard. Pass --pdf-dir DIR for PDF verification."""
import argparse
import hashlib
import json
from pathlib import Path
import re
from urllib.parse import urlsplit

ROOT = Path(__file__).resolve().parents[1]
APP = ROOT / "BloomYourBody"
books = json.loads((APP / "Resources/library.json").read_text(encoding="utf8"))
home = (APP / "Views/ContentView.swift").read_text()
shelf = (APP / "Views/LibraryShelf.swift").read_text()
reader = (APP / "Views/LibraryView.swift").read_text()
model = (APP / "Models/LibraryCatalog.swift").read_text()
project = (ROOT / "BloomYourBody.xcodeproj/project.pbxproj").read_text()
catalog = (APP / "Models/HabitCatalog.swift").read_text()
legacy_titles = re.findall(r'"([^"]+)"', " ".join(re.findall(r"legacy: \[([^\]]+)\]", catalog)))
leftover = re.search(r'leftoverTareaTitle = "([^"]+)"', catalog)
missions = [(title, "tareas" if title in {"Hacer la cama", "Abrir la ventana un momento",
                                          "Guardar una cosa en su sitio", leftover.group(1) if leftover else ""}
             else "higiene" if title in {"Lavarse la cara", "Cepillarse los dientes", "Lavarse las manos"}
             else "salud") for title in legacy_titles + ([leftover.group(1)] if leftover else [])]
expected = {
    "leo-ztd": ("zen-to-done", "https://zenhabits.net/files/Zen-to-Done.pdf", 83, 17),
    "leo-contentment": ("little-book", "https://zenhabits.s3.amazonaws.com/Little%20Book%20of%20Contentment.pdf", 111, 22),
    "leo-skill": ("lg", "https://zenhabits.s3.amazonaws.com/The%20One%20Skill%20-%20Leo%20Babauta.pdf", 76, 21),
}
guides = {"habitos": 129, "higiene": 1, "estima": 3, "dinero": 2, "estres": 10}
assert len(books) == len({b["id"] for b in books}) == len(guides) + len(expected)
assert {b["id"]: b["start"] for b in books if "edition" not in b} == guides
assert {b["id"] for b in books if "edition" in b} == set(expected)
notes = {}
for b in books:
    assert re.fullmatch(r"[a-z0-9_-]{1,64}", b["id"])
    assert all(b[k].strip() for k in ("title", "topic", "author"))
    for href in {b["url"], b.get("alternate", b["url"])}:
        url = urlsplit(href)
        assert url.scheme == "https" and url.hostname and not url.username and not url.password
    if b["id"] not in expected:
        continue
    slug, url, pages, count = expected[b["id"]]
    edition = b["edition"]
    assert b["author"] == "Leo Babauta" and b["url"] == url and b["start"] == 1
    assert edition["source"] == f"https://zenhabits.net/{slug}/"
    assert edition["summary"] and edition["pages"] == pages
    assert re.fullmatch("[a-f0-9]{64}", edition["sha256"])
    chapters = edition["chapters"]
    starts = [c["page"] for c in chapters]
    assert len(starts) == count and sorted(set(starts)) == starts and 1 <= min(starts) <= max(starts) <= pages
    for chapter, end in zip(chapters, starts[1:] + [pages + 1]):
        assert chapter["title"].strip()
        if note := chapter.get("reading"):
            assert chapter["page"] <= note["excerptPage"] < end
            assert re.fullmatch("[a-z-]+", note["id"]) and note["id"] not in notes
            assert 75 <= len(note["story"].split()) <= 180 and "\n\n" in note["story"]
            assert all(note[field].strip() for field in ["title", "translation", "practice"])
            notes[note["id"]] = (note["mission"], note["category"])
assert len(notes) == 10 and sorted(notes.values()) == sorted(missions)
assert 'https://zenhabits.net/uncopyright/' in shelf
assert 'https://zenhabits.net/open-source-blogging-feel-free-to-steal-my-content/' in shelf
assert 'Traducción propia' in shelf and 'Relato de Mini' in shelf
assert 'LibraryView()' in home and 'MiniReadingList()' in home
assert 'MiniReadingList(category: category)' not in home
assert home.count("store.toggleMission(mission)") == 1 and 'ReadingSpellView()' in home
assert 'MiniReadingView(pick: pick)' in reader and 'BookReader(book: pick.book, jump: pick.chapter.page)' in shelf
assert 'LibraryFiles.open(' in reader and 'jump == nil' in reader and 'SHA256.hash(data: data)' in reader
assert 'configuration.urlCredentialStorage = nil' in reader and 'URLSessionConfiguration.ephemeral' in reader
for token in ["MissionStore", "toggleMission(", "addXP(", "bloom_progress", "bloom_total_xp"]:
    assert token not in model + shelf + reader
for name in ["LibraryView", "LibraryShelf", "LibraryCatalog"]:
    assert project.count(f"{name}.swift in Sources") == 2
assert project.count("library.json in Resources") == 2
print("OK: catalog, 60 chapters, ten missions, credit links and static navigation checks")

parser = argparse.ArgumentParser()
parser.add_argument("--pdf-dir", type=Path, help="Reviewed originals, named by ID without leo-")
args = parser.parse_args()
if args.pdf_dir:
    import fitz
    for b in books:
        path = args.pdf_dir / (b["id"].removeprefix("leo-") + ".pdf")
        with path.open("rb") as stream:
            assert stream.read(5) == b"%PDF-", b["id"]
        with fitz.open(path) as pdf:
            assert not pdf.needs_pass and pdf.page_count >= b["start"]
            if edition := b.get("edition"):
                assert hashlib.sha256(path.read_bytes()).hexdigest() == edition["sha256"]
                assert pdf.page_count == edition["pages"]
                for i, chapter in enumerate(edition["chapters"], 1):
                    page = pdf[chapter["page"] - 1]
                    text = " ".join(page.get_text().split())
                    assert text
                    if b["id"] == "leo-skill":
                        assert f"Chapter {i} " in text
                    if b["id"] == "leo-ztd":
                        assert any(s["size"] > 16 and s["text"].strip() == str(i)
                                   for block in page.get_text("dict")["blocks"]
                                   for line in block.get("lines", []) for s in line["spans"])
                    if note := chapter.get("reading"):
                        assert pdf[note["excerptPage"] - 1].get_text().strip()
            print(b["id"], pdf.page_count, "pages OK")
