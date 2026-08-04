# Exercices — Formation MLOps Dotika

## 1. Ce que c'est

Les exercices de la formation MLOps de Dotika (cinq jours, huit blocs plus un
bonus GPU), un dossier par bloc, chacun étant l'état du projet fil rouge — un
détecteur de fraude bancaire — à la fin de ce bloc.

Ce que ce n'est pas : pendant la formation, vous construisez votre propre
dépôt `fraud-detection`, sur votre compte GitHub. Ce dépôt-ci ne le remplace
pas — c'est un filet de rattrapage, pour repartir quand on a décroché, et une
référence à relire après. La chaîne CI du bloc 6, en particulier, ne
s'exécute que sur votre dépôt à vous : les workflows livrés ici sont là pour
être lus, pas pour tourner.

À côté des dossiers de blocs, `missions/` — des exercices courts, chacun avec
son propre vérificateur. Les cinq `docker-*` sont autonomes et sans rapport
avec le détecteur de fraude : à faire avant le bloc 4, ou pour s'échauffer.
`k8s-00-la-panne` est d'une autre nature — il se joue **pendant** le bloc 6, sur
le cluster que vous venez de monter, et c'est un exercice de diagnostic : on
vous donne une panne, pas une marche à suivre.

### 1. What this is

The exercises for Dotika's MLOps training (five days, eight blocks plus a GPU
bonus), one folder per block, each being the state of the thread project — a
bank fraud detector — at the end of that block.

What this is not: during the training, you build your own `fraud-detection`
repository, on your own GitHub account. This repository does not replace it —
it is a safety net, to catch back up when you've fallen behind, and a
reference to revisit afterwards. The block 6 CI pipeline, in particular, only
runs on your own repository: the workflows shipped here are meant to be
read, not run.

Alongside the block folders, `missions/` — short exercises, each shipping its
own checker. The five `docker-*` are standalone and unrelated to the fraud
detector: work through them before block 4, or as a warm-up.
`k8s-00-la-panne` is of a different kind — it is played **during** block 6, on
the cluster you have just built, and it is a diagnosis exercise: you are
handed an outage, not a procedure.

## 2. Démarrage

```bash
git clone <url-de-ce-depot>
cd Mlops_Exercices_Dotika
./setup.sh bloc-2
source bloc-2/.venv/bin/activate
```

Puis ouvrez `bloc-2/README.md` : c'est lui qui prend le relais, dossier par
dossier. Chaque `bloc-N/README.md` dit ce que ce bloc-là ajoute, comment le
lancer en détail (au-delà de `setup.sh`), ce qu'on doit voir à l'écran une
fois lancé, et où en est le `README.md` du projet `fraud-detection` à ce
stade. Le README racine ne couvre que le dépôt dans son ensemble.

### 2. Getting started

```bash
git clone <this-repo-url>
cd Mlops_Exercices_Dotika
./setup.sh bloc-2
source bloc-2/.venv/bin/activate
```

Then open `bloc-2/README.md`: it takes over from here, folder by folder.
Each `bloc-N/README.md` states what that block adds, how to run it in detail
(beyond `setup.sh`), what you should see on screen once it's running, and
where the `fraud-detection` project's own `README.md` stands at that point.
The root README only covers the repository as a whole.

## 3. Les données

Les dossiers tournent sur un échantillon de 20 000 transactions. **Les
chiffres du cours — PR-AUC 0,7241, seuil optimal 0,991 — ne sortent que du
dataset complet** (284 807 transactions, fourni avec la formation). Sur
l'échantillon vos résultats seront différents, et c'est normal : ce n'est pas
une erreur de votre part.

Le code du cours lit `data/creditcard.csv`. `setup.sh` y dépose l'échantillon
sous ce nom-là — le code n'est pas modifié. Pour retrouver les chiffres du
cours, remplacez ce fichier par le vrai dataset avant de lancer
l'entraînement : `cp ~/creditcard.csv bloc-2/data/creditcard.csv`. `setup.sh`
n'écrase jamais un fichier déjà présent.

### 3. The data

The folders run on a sample of 20,000 transactions. **The figures from the
course — PR-AUC 0.7241, optimal threshold 0.991 — only come out of the full
dataset** (284,807 transactions, provided with the training). On the sample
your results will differ, and that's expected: it isn't a mistake on your
part.

The course code reads `data/creditcard.csv`. `setup.sh` drops the sample
there under that exact name — the code is left unmodified. To reproduce the
course's figures, replace that file with the real dataset before running
training: `cp ~/creditcard.csv bloc-2/data/creditcard.csv`. `setup.sh` never
overwrites a file that's already there.

## 4. Ce qui a été vérifié

Le parcours complet a été joué sur sa plateforme cible, déploiement compris.
Les valeurs qui en sortent sont celles que le cours enseigne : PR-AUC 0,7241
et seuil optimal 0,991 sur le dataset complet, `GATE PASSED`, les trois
sondes (démarrage 60 × 2 s, disponibilité 3 × 5 s, vivacité 3 × 10 s),
`preStop` et la grâce de 30 secondes, le self-healing qui restaure trois
réplicas, l'autoscaler à `cpu 0%/60% · min 3 · max 6`, Prometheus et Grafana
appliqués.

Chaque dossier de ce dépôt a été exécuté sur l'échantillon de 20 000
transactions :

| Dossier | Vérifié à l'exécution |
|---|---|
| `bloc-1` | `./setup.sh bloc-1` ; tous les `.py` compilés, sortie propre |
| `bloc-2` | Entraînement (PR-AUC 0,73 sur l'échantillon), `evaluate.py` (matrice de confusion, courbe précision-rappel), `tune_threshold.py` (seuil 0,985, coût 53 EUR), notebook validé par `nbformat` |
| `bloc-3` | API démarrée, les quatre guichets interrogés en `curl`, le videur testé sur trois entrées invalides (422 attendu), `/openapi.json` confirmant quatre routes ; `pytest` : 5 passed |
| `bloc-4` | Image construite (`docker build`, 758 Mo), conteneur lancé, `/health` et `/predict` interrogés **depuis le conteneur** (résultat identique au bloc 3), utilisateur non-root confirmé, `docker compose up --build` : les trois services montés et interrogés |
| `bloc-5` | Trois runs journalisés dans MLflow, modèle enregistré puis promu (`@production` → v2), cycle complet de l'API : registre joignable, serveur coupé (repli sur le fichier local), serveur relancé (retour au registre) ; `pytest` : 5 passed dans les trois configurations |
| `bloc-6` | Chaîne de CI rejouée dans l'ordre du workflow : échantillon régénéré (identique au fichier livré), `ruff check` propre, `make_ci_model.py`, `pytest` : 5 passed, `validate_data.py` (20 000 lignes, 0,1750 % de fraude), `gate.py` : **GATE PASSED** (0,7700 contre un plancher à 0,60) |
| `bloc-7` | Les six manifestes chargés et validés (13 documents YAML), API lancée : `/metrics` répond, compteur métier `fraud_verdicts_total` vérifié ; `pytest` : 5 passed ; `check_drift.py` exécuté, dérive détectée |
| `bloc-8` | `ruff check`, `pytest` (5 passed), `check_drift.py` |
| `bonus` | `bench.py` compilé |

### 4. What has been verified

The full course has been played on its target platform, deployment included.
The values it produces are the ones the course teaches: PR-AUC 0.7241 and
optimal threshold 0.991 on the full dataset, `GATE PASSED`, the three probes
(startup 60 × 2 s, readiness 3 × 5 s, liveness 3 × 10 s), `preStop` and the
30-second grace period, self-healing restoring three replicas, the autoscaler
at `cpu 0%/60% · min 3 · max 6`, Prometheus and Grafana applied.

Each folder in this repository was executed on the 20,000-transaction
sample:

| Folder | Verified by running it |
|---|---|
| `bloc-1` | `./setup.sh bloc-1`; every `.py` compiled, clean output |
| `bloc-2` | Training (PR-AUC 0.73 on the sample), `evaluate.py` (confusion matrix, precision-recall curve), `tune_threshold.py` (threshold 0.985, cost 53 EUR), notebook validated by `nbformat` |
| `bloc-3` | API started, all four endpoints called with `curl`, the bouncer tested on three invalid payloads (422 expected), `/openapi.json` confirming four routes; `pytest`: 5 passed |
| `bloc-4` | Image built (`docker build`, 758 MB), container started, `/health` and `/predict` called **from the container** (same result as block 3), non-root user confirmed, `docker compose up --build`: all three services up and queried |
| `bloc-5` | Three runs logged to MLflow, model registered then promoted (`@production` → v2), the API's full cycle: registry reachable, server stopped (falls back to the local file), server restarted (back to the registry); `pytest`: 5 passed in all three configurations |
| `bloc-6` | CI pipeline replayed in the workflow's order: sample regenerated (identical to the shipped file), `ruff check` clean, `make_ci_model.py`, `pytest`: 5 passed, `validate_data.py` (20,000 rows, 0.1750 % fraud), `gate.py`: **GATE PASSED** (0.7700 against a 0.60 floor) |
| `bloc-7` | All six manifests loaded and validated (13 YAML documents), API started: `/metrics` responds, business counter `fraud_verdicts_total` verified; `pytest`: 5 passed; `check_drift.py` run, drift detected |
| `bloc-8` | `ruff check`, `pytest` (5 passed), `check_drift.py` |
| `bonus` | `bench.py` compiled |

## 5. État du cours

État du cours au 2026-07-28. Ce dépôt est une copie, resynchronisée à la
main. Si le cours a bougé depuis cette date, c'est le cours qui fait foi.

### 5. State of the course

State of the course as of 2026-07-28. This repository is a copy,
resynchronised by hand. If the course has changed since that date, the
course is the source of truth.

## 6. Prérequis

- Python 3.11
- Jupyter, pour ouvrir `bloc-2/notebooks/01_exploration.ipynb` — installé par
  `./setup.sh bloc-2` (son `requirements.txt` le liste) ; une fois le venv
  activé, `jupyter notebook` (ou `jupyter lab`) depuis `bloc-2/` l'ouvre.
  À partir du bloc 4, `requirements.txt` se resserre aux dépendances de
  l'image de production et `jupyter` en sort, comme `pytest`/`httpx` (voir
  `bloc-4/README.md`, §1) : rien à installer pour ouvrir un notebook au-delà
  du bloc 2, il n'y en a plus ensuite.
- Docker (à partir du bloc 4)
- kubectl et kind (bloc 7)
- Une carte NVIDIA (bonus)

### 6. Prerequisites

- Python 3.11
- Jupyter, to open `bloc-2/notebooks/01_exploration.ipynb` — installed by
  `./setup.sh bloc-2` (its `requirements.txt` lists it); once the venv is
  active, `jupyter notebook` (or `jupyter lab`) from `bloc-2/` opens it.
  From block 4 onward, `requirements.txt` narrows down to the production
  image's dependencies and `jupyter` drops out, like `pytest`/`httpx` (see
  `bloc-4/README.md`, §1): nothing to install to open a notebook beyond
  block 2, there isn't one after that.
- Docker (from block 4 onward)
- kubectl and kind (block 7)
- An NVIDIA card (bonus)

## 7. Licence du dataset

Le dataset provient de [`mlg-ulb/creditcardfraud`](https://www.kaggle.com/datasets/mlg-ulb/creditcardfraud)
sur Kaggle, crédité comme dans le cours.

### 7. Dataset licence

The dataset comes from [`mlg-ulb/creditcardfraud`](https://www.kaggle.com/datasets/mlg-ulb/creditcardfraud)
on Kaggle, credited as in the course.
