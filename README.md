# Deveol Tootems – Elemental Shaman, WoW Forever

Stránka: https://kostaltomas1-lgtm.github.io/duo-plan/

- `data/deveol.json` – postava z [oficiálnej armory](https://worldofwarcraft.blizzard.com/en-gb/forever/eu/armory/character/deveol-tootems). Každé 2 hodiny ju obnoví `.github/workflows/armory.yml`, hneď sa dá spustiť v záložke Actions. Armory sa mení až po odhlásení z hry.
- `data/gear.json` – predmety pre Elemental so statmi a zdrojom, `rep.json` reputácie, `steps.json` postupy, `prep.json` enchanty a consumables, `bis.json` a `specs.json` všetky specy, `gold.json` farmy, `news.json` novinky.
- `build/build_page.py` – z `build/page.tpl.html` a dát postaví `index.html`. S názvom súboru ako argumentom postaví jeden samostatný súbor aj s obrázkami.
