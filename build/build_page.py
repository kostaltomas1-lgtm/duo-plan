# Postavi stranku z build/page.tpl.html a data/*.json.
#   python build/build_page.py              -> index.html (GitHub Pages, obrazky z img/)
#   python build/build_page.py samostatna.html -> jeden subor s vlozenymi obrazkami
import base64, json, pathlib, sys
R = pathlib.Path(__file__).resolve().parent.parent
rd = lambda n: json.loads((R / "data" / n).read_text(encoding="utf-8"))
dump = lambda x: json.dumps(x, ensure_ascii=False, separators=(",", ":")).replace("</", "<\\/")
imgs = None
if len(sys.argv) > 1:
    imgs = {p.relative_to(R / "img").with_suffix("").as_posix(): f"data:image/{'jpeg' if p.suffix == '.jpg' else 'png'};base64," + base64.b64encode(p.read_bytes()).decode()
            for p in sorted((R / "img").rglob("*.*g"))}
s = (R / "build/page.tpl.html").read_text(encoding="utf-8")
for k, v in {"DEV": rd("deveol.json"), "GEAR": rd("gear.json"), "REP": rd("rep.json"), "STEPS": rd("steps.json"), "PREP": rd("prep.json"),
             "SPECS": {k: {"b": x["b"], "st": x["st"]} for k, x in rd("specs.json").items()}, "BIS": rd("bis.json"), "GOLD": rd("gold.json"),
             "NEWS": rd("news.json")["items"], "HAVE": sorted(int(p.stem) for p in (R / "img/gear").glob("*.jpg")), "IMGS": imgs}.items():
    assert s.count(f"__{k}__") == 1, k
    s = s.replace(f"__{k}__", dump(v))
out = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else R / "index.html"
out.write_text(s, encoding="utf-8", newline="\n")
print(out, len(s))
