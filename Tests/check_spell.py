"""From repository root: python3 Tests/check_spell.py [--pdf path/to/contentment.pdf]."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
import uuid

APP = Path("BloomYourBody")
source = (APP / "Resources/spell-pages.json").read_text()
deck = json.loads(source)
book = next(b for b in json.loads((APP / "Resources/library.json").read_text()) if b["id"] == deck["bookID"])
assert book["edition"]["sha256"] == deck["editionSHA256"]
assert book["edition"]["source"] == "https://zenhabits.net/little-book/"
assert book["author"] == "Leo Babauta"
assert [p["number"] for p in deck["pages"]] == list(range(44, 49))
for p, answer in zip(deck["pages"], [1, 2, 0, 1, 2]):
    assert p["answer"] == answer and len(set(p["options"])) == 3
    assert sum(p["evidence"] in passage for passage in p["passages"]) == 1
    assert all(0 < len(t.split()) <= 36 for t in p["passages"])

project = Path("BloomYourBody.xcodeproj/project.pbxproj").read_text()
for name in ["SpellCampaign.swift in Sources", "SpellStage.swift in Sources", "spell-pages.json in Resources"]:
    assert project.count(name) == 2
app = (APP / "BloomYourBodyApp.swift").read_text()
home = (APP / "Views/ContentView.swift").read_text()
view = (APP / "Views/ReadingSpellView.swift").read_text()
stage = (APP / "Views/SpellStage.swift").read_text()
assert "ContentView()" in app and ".environmentObject(store)" in app
assert 'Section("Aventura")' in home and "ReadingSpellView()" in home and "spellStatus" in home
for token in ["SpellCampaign.bundled", "WordCanvas(", "engine.move(", "store.play(", "systemUptime",
              "accessibilityVoiceOverEnabled", "Seguir leyendo", "BookReader(book: campaign.book, jump: page.number + 1)",
              "¡Oh, no! El Rey Demonio ha decidido atacar el reino con sus comandantes. ¡Recita el hechizo!"]:
    assert token in view, token
assert "accessibilityReduceMotion" in stage and "HeroSpriteView(" in stage
assert "jump == nil" in (APP / "Views/LibraryView.swift").read_text()
for token in ["addXP(", "toggleMission(", "Timer.", "URLSession", "library.last", "asyncAfter"]:
    assert token not in view + stage
print("PASS bundled campaign, Xcode references, static Aventura → spell → reader checks", flush=True)

parser = argparse.ArgumentParser()
parser.add_argument("--pdf", type=Path)
args = parser.parse_args()
if args.pdf:
    import fitz
    assert hashlib.sha256(args.pdf.read_bytes()).hexdigest() == deck["editionSHA256"]
    with fitz.open(args.pdf) as pdf:
        assert "No permission is required" in " ".join(pdf[1].get_text().split())
        for page, phrase in zip(deck["pages"], ["our brain", "accept it for what it is",
                                                "develop them", "solitude and connection", "less-than-perfect"]):
            assert phrase in " ".join(pdf[page["number"] - 1].get_text().split())
    print("PASS original edition, permission and page-specific evidence", flush=True)

# Interpret production sources, no app build. On Linux only the Combine
# observation plumbing is stubbed. Persistence uses real Foundation defaults.
def run(files, test, *args):
    swift = "\n".join((APP / (f + ".swift")).read_text() for f in files)
    swift = swift.replace("import Combine", """#if canImport(Combine)
import Combine
#else
protocol ObservableObject: AnyObject {}
@propertyWrapper struct Published<Value> { var wrappedValue: Value }
#endif""")
    # In script mode Bundle.main is the interpreter. Point both production
    # bundle lookups at the Xcode Resources directory for the entry check.
    if test == "SpellCampaignChecks":
        swift = swift.replace("Bundle.main.url", 'Bundle(path: FileManager.default.currentDirectoryPath + "/BloomYourBody/Resources")!.url')
        swift += "\nprecondition(SpellCampaign.bundled?.pages.count == 5)\n"
    checks = Path("Tests", test + ".swift").read_text().replace("@main\n", "")
    entry = test + ".main()" if test == "ReadingSpellChecks" else "try MainActor.assumeIsolated { try " + test + ".main() }"
    subprocess.run(["swift", "-", *args], input=swift + "\n" + checks + "\n" + entry + "\n",
                   text=True, check=True)

missions = ["Models/Mission", "Models/Habit", "Models/HabitCatalog", "Models/GardenFlower",
            "Models/HabitAssigner", "Store/MissionStore"]
run(["Models/ReadingSpell"], "ReadingSpellChecks")
suite = "SpellRegression-" + str(uuid.uuid4())
for mode in ["write", "read"]:
    run(missions, "MissionStoreChecks", suite, mode)
run(missions + ["Models/ReadingSpell", "Models/LibraryCatalog", "Models/SpellCampaign"], "SpellCampaignChecks")
