# Runs - block 2 (course reference figures - replace them with yours)

> Chiffres du cours, mesurés sur le **dataset complet** (284 807 lignes,
> `creditcard.csv`) — pas sur l'échantillon `data/sample.csv` fourni par ce
> dépôt d'exercices. En lançant `train.py` et `tune_threshold.py` sur
> l'échantillon, vos propres chiffres seront différents ; remplacez cette
> table par les vôtres.
>
> Course figures, measured on the **full dataset** (284,807 rows,
> `creditcard.csv`) — not on the `data/sample.csv` sample this exercises
> repository ships. Running `train.py` and `tune_threshold.py` on the
> sample will give you different numbers of your own; replace this table
> with yours.

Run 1's cost was measured outside this walkthrough: tune_threshold.py only
exists from step 11 on, and by then the model already carries amount_log and hour.

| run | change                   | PR-AUC | threshold | cost (EUR) | verdict |
|-----|--------------------------|--------|-----------|------------|---------|
| 1   | baseline (class_weight)  | 0.72   | 0.50      | 21659      | ref     |
| 2   | + amount_log, hour       | 0.72   | 0.50      | 23313      | tie     |
| 3   | threshold tuned on cost  | 0.72   | 0.99      | 2293       | keep    |
| 4   | SMOTE vs class_weight    | 0.73   | 0.99      | 2113       | tie     |
