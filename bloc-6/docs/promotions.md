> Journal des promotions — un paragraphe par décision, écrit par
> `scripts/promote.py` (ou à la main, format identique). L'entrée ci-dessous
> a été rédigée en vérifiant ce dossier, avec les runs réellement produits
> par `data/sample.csv` — pas les chiffres du cours (voir `docs/runs.md`).
>
> Promotion log — one paragraph per decision, written by
> `scripts/promote.py` (or by hand, in the same format). The entry below
> was written by checking this folder, with the runs actually produced
> from `data/sample.csv` — not the course figures (see `docs/runs.md`).

## 2026-07-28 - fraud-detector v2 -> @production
- why: lowest measured cost of the three runs (116 EUR against 311 and 555;
  euro cost is this project's decision metric - see `docs/cadrage.md` - not
  PR-AUC alone, which is here the lowest of the three: 0.7206 against 0.7337
  and 0.8956)
- who: dotika (checking this folder)
- rollback: same script with `version=1`
