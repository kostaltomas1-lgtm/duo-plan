# Duo plán 48 → 60 (WoW Forever)

Spoločný checklist questov a gearu pre dvojicu shaman (Deveol) + druid (Dreamer)
a addon **DuoPlan** do hry.

- **Stránka:** https://kostaltomas1-lgtm.github.io/duo-plan/ (funguje, keď je repo verejné a zapnuté GitHub Pages)
- **Addon:** [DuoPlan.zip](DuoPlan.zip) – rozbaliť do `World of Warcraft\_forever_\Interface\AddOns\`

## Ako si posielať postup

- **Na webe:** tlačidlo *Poslať odkaz s postupom* → pošli odkaz kamošovi kamkoľvek.
  Keď naň klikne, stránka mu ponúkne načítať tvoj postup (prepíše len tvoj stĺpec).
- **V hre:** keď ste v party a obaja máte addon, postup sa posiela sám.
- Kód postupu (`DUO2.…`) je rovnaký na webe aj v addone (`/duo kod`, `/duo import`).

Každý má svoje odškrtnutia uložené u seba (prehliadač / SavedVariables). Na stránke nie je žiadny server ani účet.

## Zapnutie stránky (raz)

1. **Settings → General → Danger Zone → Change visibility → Public**
   (GitHub Pages je zadarmo len pre verejné repo).
2. **Settings → Pages → Build and deployment → Source: Deploy from a branch → Branch: `main`, priečinok `/ (root)` → Save.**
3. Asi o minútu beží stránka na adrese vyššie.

## Úpravy

Dáta sú v `data/S.json` (questy, gear) a `data/CMP.json` (porovnanie zdrojov).
Po zmene:

```bash
bash build/make.sh   # postaví addon/DuoPlan/Data.lua, index.html a DuoPlan.zip
bash build/test.sh   # test addonu proti simulovanému WoW API (lua5.1)
python3 -m http.server 8765 &  # test stránky (Playwright):
node build/test_page.js http://localhost:8765/
```

Zmena poradia alebo počtu riadkov zmení verziu kódu postupu – starý kód sa potom
odmietne a obaja potrebujete novú verziu stránky aj addonu.

| Súbor | Čo to je |
|---|---|
| `index.html` | stránka (generovaná z `build/page.tpl.html`) |
| `DuoPlan.zip` | addon na stiahnutie (generovaný) |
| `addon/DuoPlan/` | zdroják addonu; `Data.lua` je generovaný |
| `build/` | build skripty a testy |

## Patch novinky (buff / nerf)

Na úvodnej stránke „Na rade“ sa zobrazujú buffy a nerfy pre Druida a Shamana
z oficiálnych WoW: Forever hotfixov od Blizzardu. Každá novinka má erb povolania
(shaman blesk, druid pazúry) so zelenou šípkou hore pri buffe a červenou dole pri nerfe.
Údaje sú v `data/news.json`, stránka ich načíta pri otvorení, rebuild netreba.

Denný check v Claude Code spustí `python3 build/patch_check.py data/news.json`,
nové zmeny roztriedi na buff/nerf, dopíše ich do `items` a ich kľúče do `seen`, commitne a pushne.
