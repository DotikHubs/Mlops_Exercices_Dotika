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
- why: coût mesuré le plus bas des trois runs (116 EUR contre 311 et 555 ;
  le coût en euros est la métrique de décision du projet — voir
  `docs/cadrage.md` — pas le PR-AUC seul, qui est ici le plus faible des
  trois : 0.7206 contre 0.7337 et 0.8956)
- who: dotika (vérification de ce dossier)
- rollback: même script avec `version=1`
