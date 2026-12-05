# Jednorazovo: sparuje gear z data/S.json s Classic databazou itemov a stiahne ikony do img/.
# Pouzitie (z korena repa):
#   curl -o /tmp/items.json https://raw.githubusercontent.com/nexus-devs/wow-classic-items/master/data/json/data.json
#   git clone --depth 1 --filter=blob:none --no-checkout --branch classic https://github.com/Gethe/wow-ui-textures /tmp/tex
#   git -C /tmp/tex ls-tree -r --name-only HEAD ICONS PaperDoll > /tmp/tex-files.txt
#   python3 -I build/fetch_icons.py /tmp/items.json /tmp/tex-files.txt
# Vystup: data/items.json (riadok gearu -> ikona, kvalita, ID) a obrazky v img/.
import json, os, re, sys, urllib.request

ITEMS, FILES = sys.argv[1], sys.argv[2]
RAW = "https://raw.githubusercontent.com/Gethe/wow-ui-textures/classic/"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
norm = lambda s: re.sub(r"[^a-z0-9]", "", s.lower())

files = {}
for ln in open(FILES):
    ln = ln.strip()
    if ln.upper().endswith(".PNG"):
        files[ln.lower()] = ln

db = {}
for x in json.load(open(ITEMS)):
    if isinstance(x, dict) and x.get("name") and x.get("icon"):
        db.setdefault(norm(x["name"]), x)

# ilustracne ikony pre itemy, ktore v Classic databaze nie su (nove vo WoW Forever)
FALLBACK = {"Hlava": "INV_Helmet_04", "Krk": "INV_Jewelry_Necklace_07", "Plecia": "INV_Shoulder_02",
            "Plášť": "INV_Misc_Cape_02", "Hruď": "INV_Chest_Chain_05", "Zápästie": "INV_Bracer_04",
            "Ruky": "INV_Gauntlets_04", "Pás": "INV_Belt_04", "Nohy": "INV_Pants_04", "Topánky": "INV_Boots_05",
            "Prsteň": "INV_Jewelry_Ring_04", "Trinket": "INV_Misc_Gem_Pearl_04", "Zbraň": "INV_Axe_04",
            "2H": "INV_Axe_09", "Off-hand": "INV_Shield_04", "Totem": "INV_Relics_TotemofRage",
            "Idol": "INV_Relics_IdolofFerocity", "Set": "INV_Chest_Chain_05"}
SLOTS = {"head": "Head", "neck": "Neck", "shoulder": "Shoulder", "back": "Chest", "chest": "Chest",
         "wrist": "Wrists", "hands": "Hands", "waist": "Waist", "legs": "Legs", "feet": "Feet",
         "finger": "Finger", "trinket": "Trinket", "main": "MainHand", "off": "SecondaryHand", "relic": "Relic"}
EXTRA = {"class-s": "ClassIcon_Shaman", "class-d": "ClassIcon_Druid", "spec-enh": "Spell_Nature_LightningShield",
         "spec-resto": "Spell_Nature_MagicImmunity", "spec-tank": "Ability_Racial_BearForm",
         "spec-balance": "Spell_Nature_StarFall", "spec-lvl": "INV_Misc_Book_09", "unknown": "INV_Misc_QuestionMark"}

def base_slot(sl):
    return re.sub(r"\s*(\d|\(.*\))\s*$", "", sl).strip()

need = {}
def want(icon):
    key = ("icons/" + icon + ".png").lower()
    if key not in files: return None
    need[icon.lower()] = files[key]
    return icon.lower()

out = {}
S = json.load(open(os.path.join(ROOT, "data", "S.json")))
for s in S:
    for g in s["groups"]:
        for r in g["rows"]:
            if r["k"] != "g": continue
            names = []
            for part in r["n"].split(" alebo "):
                part = part.split("→")[-1]
                for p2 in part.split(" + "):
                    names.append(re.sub(r"\s*\(.*?\)\s*$", "", p2).strip())
            hit = next((db[norm(n)] for n in names if norm(n) in db), None)
            ic = want(hit["icon"]) if hit else None
            if ic:
                out[r["id"]] = {"i": ic, "q": hit.get("quality"), "id": int(hit["itemId"]), "real": True}
            else:
                fb = FALLBACK.get(base_slot(r["sl"]), "INV_Misc_QuestionMark")
                out[r["id"]] = {"i": want(fb) or want("INV_Misc_QuestionMark"), "q": None, "real": False}
for k, v in EXTRA.items(): want(v)

os.makedirs(os.path.join(ROOT, "img", "icons"), exist_ok=True)
os.makedirs(os.path.join(ROOT, "img", "slots"), exist_ok=True)
def get(path, dest):
    if os.path.exists(dest): return
    with urllib.request.urlopen(RAW + urllib.request.quote(path), timeout=30) as resp:
        data = resp.read()
    if not data.startswith(b"\x89PNG"): raise SystemExit("nie je PNG: " + path)
    open(dest, "wb").write(data)
for low, path in need.items(): get(path, os.path.join(ROOT, "img", "icons", low + ".png"))
for key, name in SLOTS.items():
    p = files.get(("paperdoll/ui-paperdoll-slot-" + name + ".png").lower())
    if p: get(p, os.path.join(ROOT, "img", "slots", key + ".png"))
json.dump({"rows": out, "extra": {k: v.lower() for k, v in EXTRA.items()}},
          open(os.path.join(ROOT, "data", "items.json"), "w"), ensure_ascii=False, indent=0)
print("riadkov", len(out), "realnych", sum(v["real"] for v in out.values()), "ikon", len(need))
