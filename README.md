# Deveol – shaman vo WoW Forever

Stránka: https://kostaltomas1-lgtm.github.io/duo-plan/

- **Výbava:** prebis pre Elemental, Enhancement a Restoration, slot po slote
- **Talenty** a **gold farmy** pre shamana na level 60
- **Všetky classy:** talenty, poradie statov a prebis pre Hordu, 27 specov
- Questy, Leatherworking a reputácie na odškrtávanie (ukladá sa v prehliadači)

## Úpravy

Dáta sú v `data/`: `S.json` (questy, gear), `CMP.json` (porovnanie zdrojov), `specs.json` (classy),
`gold.json` (farmy), `news.json` (buffy a nerfy). Po zmene:

```bash
python build/build_page.py                    # postaví index.html
python build/build_page.py samostatna.html    # jeden súbor s vloženými obrázkami
```

Údaje pre classy sú z [Timesaver](https://timesaver.gg/tools/wow-forever/bis), stav k 22. 12. 2026.

`addon/` a `DuoPlan.zip` sú zo starej verzie pre dvoch hráčov a so stránkou už nespolupracujú.
