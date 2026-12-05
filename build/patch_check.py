"""Nájde nové zmeny pre Druida a Shamana v oficiálnych WoW: Forever článkoch od Blizzardu.

Použitie: python3 build/patch_check.py [data/news.json] > /tmp/nove.json
Vypíše JSON {"new":[...]} – len odrážky, ktorých kľúč ešte nie je v news.json["seen"].
Klasifikáciu buff/nerf a slovenský text robí až človek alebo Claude, skript len zbiera.
"""
import hashlib, html, json, re, sys, urllib.request
from html.parser import HTMLParser

BASE = 'https://worldofwarcraft.blizzard.com'
LIST = BASE + '/en-us/news'
CLS = {'Druid': 'd', 'Shaman': 's'}
SPECS = {'Balance', 'Feral', 'Guardian', 'Restoration', 'Enhancement', 'Elemental'}
DATE = re.compile(r'^(January|February|March|April|May|June|July|August|September|October|November|December) (\d{1,2}), (\d{4})$')
MON = {m: i + 1 for i, m in enumerate('January February March April May June July August September October November December'.split())}


def get(url):
    req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0 (duo-plan patch check)'})
    return urllib.request.urlopen(req, timeout=30).read().decode('utf-8', 'replace')


class Article(HTMLParser):
    """Prejde vnorené <ul><li><strong>Druid</strong><ul><li>…</li></ul></li></ul> a pamätá si cestu nadpisov."""

    def __init__(self):
        super().__init__()
        self.date = None; self.stack = []; self.buf = None; self.strong = None; self.p = None
        self.out = []; self.title = ''; self._t = False

    def handle_starttag(self, tag, a):
        if tag == 'title': self._t = True
        if tag == 'p': self.p = ''
        if tag == 'li':
            self.stack.append({'label': None, 'text': ''})
        if tag == 'strong':
            self.strong = ''; self.first = bool(self.stack) and not self.stack[-1]['text'].strip()

    def handle_endtag(self, tag):
        if tag == 'title': self._t = False
        if tag == 'strong' and self.strong is not None:
            st = self.strong.strip(); self.strong = None
            if self.stack and self.first and self.stack[-1]['label'] is None:
                self.stack[-1]['label'] = st
        if tag == 'p' and self.p is not None:
            m = DATE.match(self.p.strip())
            if m: self.date = f'{m[3]}-{MON[m[1]]:02d}-{int(m[2]):02d}'
            self.p = None
        if tag == 'li' and self.stack:
            li = self.stack.pop(); txt = re.sub(r'\s+', ' ', li['text']).strip()
            if not txt or (li['label'] is not None and txt == li['label']):
                return  # len nadpis (Druid, Feral…), odrážky pod ním sa zapísali samé
            path = [x['label'] for x in self.stack if x['label']]
            cls = next((CLS[x] for x in path if x in CLS), None)
            if cls is None:
                m = re.search(r'\b(Druids?|Shamans?)\b', txt)
                cls = CLS[m[1].rstrip('s')] if m else None
            if cls and self.date:
                spec = next((x for x in path if x in SPECS), '')
                self.out.append({'date': self.date, 'cls': cls, 'spec': spec, 'text': txt,
                                 'note': txt.startswith('Developers')})

    def handle_data(self, d):
        if self._t: self.title += d
        if self.p is not None: self.p += d
        if self.strong is not None: self.strong += d
        if self.stack: self.stack[-1]['text'] += d


def articles():
    links = re.findall(r'href="(?:/en-us)?/news/(\d+)/([a-z0-9-]+)"', get(LIST))
    seen = []
    for nid, slug in links:
        if 'forever' in slug and re.search(r'hotfix|patch|tuning|class|balance|update|notes', slug) and nid not in [s[0] for s in seen]:
            seen.append((nid, slug))
    return [f'{BASE}/en-us/news/{nid}/{slug}' for nid, slug in seen]


def key(r):
    return hashlib.sha1(f"{r['date']}|{r['cls']}|{r['text']}".encode()).hexdigest()[:12]


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else 'data/news.json'
    try: known = set(json.load(open(path)).get('seen', []))
    except FileNotFoundError: known = set()
    new, srcs = [], []
    for url in articles():
        a = Article(); a.feed(get(url))
        srcs.append({'url': url, 'title': html.unescape(a.title).strip(), 'rows': len(a.out)})
        for r in a.out:
            r['key'] = key(r); r['src'] = url
            if r['key'] not in known and r['key'] not in {x['key'] for x in new}: new.append(r)
    json.dump({'articles': srcs, 'new': sorted(new, key=lambda r: (r['date'], r['cls']))}, sys.stdout, ensure_ascii=False, indent=1)


if __name__ == '__main__':
    main()
