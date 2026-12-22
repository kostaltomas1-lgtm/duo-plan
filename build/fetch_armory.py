# Stiahne postavu z oficialnej armory a ulozi ju do data/deveol.json.
# Ked armory neodpovie alebo zmeni tvar, skonci chybou a stary subor necha tak.
import json, pathlib, re, sys, urllib.request
R = pathlib.Path(__file__).resolve().parent.parent
URL = "https://worldofwarcraft.blizzard.com/en-gb/forever/eu/armory/character/deveol-tootems"
SLOT = {"head": "head", "neck": "neck", "shoulder": "shoulder", "back": "back", "chest": "chest", "wrist": "wrist", "hand": "hands",
        "waist": "waist", "leg": "legs", "foot": "feet", "leftFinger": "finger1", "rightFinger": "finger2", "leftTrinket": "trinket1",
        "rightTrinket": "trinket2", "weapon": "main", "offhand": "off", "offHand": "off", "ranged": "relic"}
STAT = {"SPELL_POWER": "sp", "INTELLECT": "int", "STAMINA": "sta", "MANA_REGENERATION": "mp5"}


def get(url):
    q = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
    return urllib.request.urlopen(q, timeout=40).read()


def state(path=""):
    t = get(URL + path).decode("utf-8")
    m = json.JSONDecoder().raw_decode(t[t.index("model = ") + 8:])[0]
    return m["reactMounts"][0]["initialState"]


def item(x):
    st = {}
    for s in x.get("stats", []):
        k, v = s["type"]["type"], s["value"]
        if k == "HIT_RATING": st["hit"] = round(v / 10, 2)
        elif k == "CRIT_RATING": st["crit"] = round(v / 14, 2)
        elif k in STAT: st[STAT[k]] = v
    fx = []
    for s in x.get("spells", []):
        d = s.get("description", "")
        m = re.search(r"damage and healing done by magical spells and effects by up to (\d+)", d)
        if d.startswith("Equip") and m: st["sp"] = st.get("sp", 0) + int(m[1])
        if d: fx.append(d)
    e = [re.sub(r"^Enchanted: ", "", y["display_string"]) for y in x.get("enchantments", [])
         if y["enchantment_slot"].get("type") == "PERMANENT"]
    ic = next((a["value"] for a in x["media"]["content"]["assets"] if a["key"] == "icon"), "")
    return {"id": x["id"], "n": x["name"], "q": x["quality"]["name"], "t": x["inventory_type"]["type"], "st": st, "ench": e, "fx": fx, "ic": ic}


c = state()["character"]
rep = state("/reputation")["reputations"]["reputations"]
stats = {s["enum"]: s["value"].get("value") for g in c["stats"]["groups"] for s in g["stats"]}
out = {
    "at": c["lastUpdatedTimestamp"]["iso8601"], "url": URL, "name": c["name"], "surname": c["surname"], "level": c["level"],
    "race": c["race"]["name"], "cls": c["class"]["name"], "realm": c["ruleset"]["name"], "guild": (c.get("guild") or {}).get("name"),
    "hk": c["pvp"]["honorableKills"]["value"], "avatar": c["avatar"]["url"],
    "stats": {k: stats.get(v) for k, v in {"hp": "HEALTH", "mana": "MANA", "sp": "SPELLPOWER", "int": "INTELLECT", "sta": "STAMINA"}.items()},
    "gear": {SLOT[k]: item(x) for k, x in c["gear"].items() if k in SLOT and x},
    "prof": [[p["name"], t["skillPoints"], t["maxSkillPoints"]] for g in ("primaries", "secondaries")
             for p in c["professions"].get(g, []) for t in p["tiers"][:1]],
    "spec": [[s["name"].replace(" Combat", ""), s["spentPoints"], [[t["name"], t["rank"]] for t in s["talents"] if t.get("rank")]] for s in c["specs"]],
    "rep": {x["id"]: [x["name"], x["standing"], x["value"], x["maxValue"]] for g in rep for x in g["reputations"]},
}
if len(out["gear"]) < 5 or not out["rep"]:
    sys.exit("Armory vratila neuplne data, nic nemenim.")
for x in out["gear"].values():
    f = R / f"img/gear/{x['id']}.jpg"
    if x["ic"].startswith("https://render.worldofwarcraft.com/") and not f.exists():
        try: f.write_bytes(get(x["ic"]))
        except OSError as e: print("ikona", x["id"], e)
(R / "data/deveol.json").write_text(json.dumps(out, ensure_ascii=False, indent=1) + "\n", encoding="utf-8", newline="\n")
print(out["name"], out["level"], out["at"], len(out["gear"]), "kusov,", len(out["rep"]), "reputacii")
