# Generuje DuoPlan/Data.lua zo zdrojovych dat stranky (S.json).
# Odstrani diakritiku (fonty vo WoW ju nemaju) a doplni qn/gn pre automaticke odskrtavanie.
import json, re, sys, unicodedata
S = json.load(open(sys.argv[1]))
out = sys.argv[2]
TABS = {"teraz": "Maraudon", "hinterlands": "Hinterlands", "dalej": "50-60",
        "leveling": "Leveling", "prebis": "Prebis", "lw": "LW + rep"}
# riadky, ktore nie su jeden konkretny quest (popisy, skupiny) - bez auto-odskrtnutia
NOAUTO = {"o1", "o2", "o3", "o4", "o5", "o6", "o7", "h11", "r6"}
REPL = {"–": "-", "—": "-", "→": "->", "·": "-", "×": "x", "„": '"', "“": '"', "”": '"',
        "‘": "'", "’": "'", "…": "...", "≈": "~", "½": "1/2", "°": "", "✓": "v"}

def ascii_(s):
    s = re.sub(r"<[^>]+>", "", s or "")
    for a, b in REPL.items(): s = s.replace(a, b)
    s = unicodedata.normalize("NFKD", s)
    s = "".join(c for c in s if not unicodedata.combining(c))
    bad = {c for c in s if ord(c) > 126}
    if bad: raise SystemExit(f"non-ascii {bad!r} in {s!r}")
    return s

def clean_title(t):
    t = re.sub(r"^(Shaman|Druid):\s*", "", t.strip())
    t = re.sub(r"\s*\([^)]*\)\s*$", "", t)
    return ascii_(t).strip()

def quest_names(r):
    if r["k"] != "q" or r["id"] in NOAUTO or r.get("lv", "—") == "—": return None
    last = r["n"].split("→")[-1]
    return [clean_title(x) for x in last.split("·")]

def gear_names(r):
    return [ascii_(x.split("→")[-1]).strip() for x in r["n"].split(" alebo ")]

def lua(v):
    if isinstance(v, bool): return "true" if v else "false"
    if isinstance(v, (int, float)): return str(v)
    if isinstance(v, str):
        return '"' + v.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'
    if isinstance(v, list): return "{" + ",".join(lua(x) for x in v) + "}"
    if isinstance(v, dict): return "{" + ",".join(f"{k}={lua(x)}" for k, x in v.items()) + "}"
    raise TypeError(v)

secs = []
for s in S:
    sec = {"id": s["id"], "tab": TABS[s["id"]], "h": ascii_(s["h"]), "lead": ascii_(s.get("lead", "")),
           "notes": [ascii_(t) for _, t in s.get("notes", [])], "groups": []}
    for g in s["groups"]:
        rows = []
        for r in g["rows"]:
            if r["k"] == "q":
                row = {"k": "q", "id": r["id"], "n": ascii_(r["n"]), "lv": ascii_(r.get("lv", "-")),
                       "e": bool(r.get("e")), "w": ascii_(r.get("w")), "t": ascii_(r.get("t")), "r": ascii_(r.get("r"))}
                qn = quest_names(r)
                if qn: row["qn"] = qn
            else:
                row = {"k": "g", "id": r["id"], "o": r["o"], "sp": ascii_(r["sp"]), "sl": ascii_(r["sl"]),
                       "n": ascii_(r["n"]), "src": ascii_(r.get("src")), "alt": ascii_(r.get("alt")),
                       "gn": gear_names(r)}
            rows.append(row)
        sec["groups"].append({"h": ascii_(g["h"]), "rows": rows})
    secs.append(sec)

with open(out, "w") as f:
    f.write("-- vygenerovane z rovnakych dat ako webova stranka (gen_data.py)\n")
    f.write("-- qn = nazvy questov, po ktorych odovzdani sa riadok odskrtne sam; gn = nazvy itemov pri nasadeni\n")
    f.write("local _, ns = ...\nns.D = " + lua({"sections": secs}) + "\n")
print("ok", sum(len(g["rows"]) for s in secs for g in s["groups"]), "rows")
