# Bloc 2 — le modèle

## 1. Ce que ce bloc ajoute

Le premier bloc qui calcule vraiment : une exploration en notebook, puis un
modèle entraîné par un script rejouable.

- `notebooks/01_exploration.ipynb` — les quatre questions posées par le site
  sur le dataset (déséquilibre des classes, montant des fraudes, heures à
  risque, variables `V14`/`V17`) : une cellule de code par question, précédée
  de son énoncé et suivie d'une cellule markdown vide qui invite à y
  répondre. Les réponses ne sont **pas** pré-remplies : ce sont les
  conclusions de l'apprenant, pas un corrigé.
- `src/train/train.py` — le script rejouable, dans son état final après les
  trois tours d'itération du bloc (feature engineering, seuil au coût
  métier, essai SMOTE) : `add_features` (`amount_log`, `hour`) est en place,
  et `train()` est revenu au champion (`class_weight="balanced"`) après
  l'essai SMOTE, écarté au run 4. Trois constantes en tête du fichier —
  `DATA_PATH`, `MODELS_DIR`, `RANDOM_STATE` — et elles ne sont **jamais**
  redéfinies dans la suite du cours.
- `src/train/tune_threshold.py` — balaie les seuils de décision et garde
  celui qui minimise le coût métier (15 EUR par fausse alerte).
- `src/train/evaluate.py` — matrice de confusion au seuil retenu, courbe
  precision/recall sauvée dans `reports/pr_curve.png`, et les dix fraudes
  manquées les plus coûteuses.
- `requirements.txt` — les dépendances installées à l'étape 2 du bloc
  (`numpy`, `pandas`, `scikit-learn`, `matplotlib`, `joblib`, `jupyter`).
  L'essai SMOTE de l'étape 12 installe `imbalanced-learn`, mais cet essai est
  abandonné à l'étape 13 : le paquet ne figure donc pas ici, à l'image du
  code publié.
- `docs/runs.md` — le tableau de suivi des runs, tenu à la main comme un
  futur MLflow.

Pas de changement au `.gitignore` ni au `README.md` du projet `fraud-detection`
à ce stade (voir § 4).

### 1. What this block adds

The first block that actually computes something: exploration in a notebook,
then a model trained by a script you can rerun.

- `notebooks/01_exploration.ipynb` — the four questions the site asks about
  the dataset (class imbalance, fraud amounts, at-risk hours, the `V14`/`V17`
  variables): one code cell per question, preceded by its prompt and
  followed by an empty markdown cell inviting an answer. The answers are
  **not** pre-filled: they're the learner's own conclusions, not a model
  answer.
- `src/train/train.py` — the rerunnable script, in its final state after the
  block's three rounds of iteration (feature engineering, cost-driven
  threshold, SMOTE attempt): `add_features` (`amount_log`, `hour`) is in
  place, and `train()` is back to the champion (`class_weight="balanced"`)
  after the SMOTE attempt, dropped at run 4. Three constants at the top of
  the file — `DATA_PATH`, `MODELS_DIR`, `RANDOM_STATE` — and they are
  **never** redefined for the rest of the course.
- `src/train/tune_threshold.py` — sweeps decision thresholds and keeps the
  one that minimizes business cost (€15 per false alert).
- `src/train/evaluate.py` — confusion matrix at the chosen threshold,
  precision-recall curve saved to `reports/pr_curve.png`, and the ten
  costliest missed frauds.
- `requirements.txt` — the dependencies installed at the block's step 2
  (`numpy`, `pandas`, `scikit-learn`, `matplotlib`, `joblib`, `jupyter`). The
  SMOTE attempt at step 12 installs `imbalanced-learn`, but that attempt is
  abandoned at step 13: the package therefore doesn't appear here, matching
  the published code.
- `docs/runs.md` — the run-tracking table, kept by hand like a future
  MLflow.

No change to the `.gitignore` or to the `fraud-detection` project's
`README.md` at this stage (see § 4).

## 2. Comment le lancer

```bash
cd ~/Mlops_Exercices_Dotika
./setup.sh bloc-2
cd bloc-2 && source .venv/bin/activate
python -m src.train.train
python -m src.train.evaluate
python -m src.train.tune_threshold
```

`setup.sh` crée le venv, installe `requirements.txt`, dépose l'échantillon
sous le nom `data/creditcard.csv` (voir § 3 pour la raison de ce nom) et lance
déjà `python -m src.train.train` une première fois.

### 2. How to run it

```bash
cd ~/Mlops_Exercices_Dotika
./setup.sh bloc-2
cd bloc-2 && source .venv/bin/activate
python -m src.train.train
python -m src.train.evaluate
python -m src.train.tune_threshold
```

`setup.sh` creates the venv, installs `requirements.txt`, drops the sample
under the name `data/creditcard.csv` (see § 3 for why that name) and already
runs `python -m src.train.train` once.

## 3. Ce qu'on doit voir

Le site l'annonce ainsi : un entraînement qui va au bout, `models/model.pkl`
et `models/scaler.pkl` sur le disque, un PR-AUC affiché.

| mesure                | échantillon (ce dépôt) | cours (dataset complet) |
|------------------------|------------------------|--------------------------|
| PR-AUC                 | 0,73                   | 0,72                     |
| seuil optimal (coût)   | 0,985                  | 0,991                    |

Le jeu de test de l'échantillon ne contient que 7 fraudes — la matrice de
confusion obtenue le montre directement (`TN=3993 FP=0 FN=2 TP=5`, soit
2 + 5 = 7 positifs), là où le dataset complet du cours en compte 492 (le
site l'annonce dès l'exploration : 0,17 % de fraudes). Une aire sous la
courbe précision-rappel calculée sur sept positifs n'est pas une mesure de
précision, c'est un ordre de grandeur : une seule inversion de rang parmi
ces sept fraudes déplace le résultat de plusieurs centièmes. C'est pourquoi
le PR-AUC est arrondi à deux décimales ci-dessus (le script, lui, continue
d'en afficher quatre — c'est le code du cours, on n'y touche pas). Ce qu'il
faut retenir : l'ordre de grandeur rejoint celui du cours, pas que les
décimales se ressemblent — le bloc 2 enseigne justement à se méfier des
métriques qui rassurent.

`tune_threshold.py` affiche, sur l'échantillon : coût à 0,50 = 263 EUR, coût
au meilleur seuil (0,985) = 53 EUR.

Sur Mac Apple Silicon, neuf lignes rouges de `RuntimeWarning`
(`divide by zero encountered in matmul`, `overflow encountered in matmul`,
`invalid value encountered in matmul`, pointant `_linear_loss.py` et
`extmath.py`) s'affichent avant le résultat de l'entraînement, et trois de
plus à chaque appel de `evaluate.py` ou `tune_threshold.py` : c'est un
artefact des wheels numpy 2.1.x sur arm64, qui passent par Accelerate. Le
résultat n'est pas affecté — le PR-AUC imprimé juste après reste le bon, et
il est reproductible d'un run à l'autre. Elles n'apparaissent ni sur Ubuntu
ni sous WSL2 : un étudiant sur ces plateformes ne les verra jamais, ce n'est
pas un signe qu'il a raté quelque chose. Rien à corriger, rien à installer :
on lit la ligne `PR-AUC (test)` et on continue.

### 3. What you should see

The site announces it this way: a training run that completes,
`models/model.pkl` and `models/scaler.pkl` on disk, a PR-AUC printed out.

| measure                | sample (this repo)     | course (full dataset)   |
|------------------------|-------------------------|--------------------------|
| PR-AUC                 | 0.73                    | 0.72                     |
| optimal threshold (cost) | 0.985                 | 0.991                    |

The sample's test set holds only 7 frauds — the confusion matrix you get
shows it directly (`TN=3993 FP=0 FN=2 TP=5`, i.e. 2 + 5 = 7 positives),
against the course's full dataset, which has 492 (the site announces it as
early as the exploration: 0.17 % fraud). An area under the precision-recall
curve computed on seven positives isn't a precision measurement, it's an
order of magnitude: a single rank swap among those seven frauds shifts the
result by several hundredths. That's why the PR-AUC is rounded to two
decimal places above (the script itself keeps printing four — that's the
course's code, left untouched). What matters: the order of magnitude
matches the course's, not that the decimals look alike — block 2 is exactly
where the course teaches you to distrust reassuring metrics.

`tune_threshold.py` prints, on the sample: cost at 0.50 = €263, cost at the
best threshold (0.985) = €53.

On Mac Apple Silicon, nine red lines of `RuntimeWarning`
(`divide by zero encountered in matmul`, `overflow encountered in matmul`,
`invalid value encountered in matmul`, pointing at `_linear_loss.py` and
`extmath.py`) print before the training result, and three more on every call
to `evaluate.py` or `tune_threshold.py`: this is an artifact of the numpy
2.1.x wheels on arm64, which go through Accelerate. The result is
unaffected — the PR-AUC printed right after remains correct, and it's
reproducible from run to run. They don't appear on Ubuntu or under WSL2: a
student on those platforms will never see them, which is not a sign they
missed something. Nothing to fix, nothing to install: read the `PR-AUC
(test)` line and move on.

## 4. Le README du projet

Votre projet a lui aussi un `README.md` — écrasé ici par ce mode d'emploi,
qui a besoin de la place : c'est lui que GitHub affiche à l'ouverture du
dossier. À ce stade du cours, celui de `fraud-detection` contient encore
exactement ceci (inchangé depuis le bloc 1) :

```
# fraud-detection
```

### 4. The project's README

Your project also has its own `README.md` — overwritten here by this
walkthrough, which needs the room: it's the one GitHub displays when the
folder is opened. At this point in the course, `fraud-detection`'s still
contains exactly this (unchanged since block 1):

```
# fraud-detection
```
