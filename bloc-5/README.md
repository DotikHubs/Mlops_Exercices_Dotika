# Bloc 5 — MLflow

## 1. Ce que ce bloc ajoute

Jusqu'ici, un entraînement était une ligne de terminal et un fichier écrit :
aucune trace de ce qui avait été essayé, ni de ce qui tournait vraiment en
production. Ce bloc journalise chaque entraînement comme une expérience
MLflow, et fait du modèle servi une **version désignée** du registre, plutôt
que « le dernier fichier écrit sur le disque ».

- `src/train/train.py` — réécrit. La science ne change pas depuis le bloc 2
  (split stratifié, `class_weight`, coût en euros, mêmes features), mais le
  livrable change : le scaler entre **dans** un `Pipeline` scikit-learn avec
  le classifieur, et l'ensemble est journalisé (`mlflow.log_params`,
  `mlflow.log_metrics`, `mlflow.log_artifact` pour la courbe précision-rappel
  et les pires fraudes manquées, `mlflow.sklearn.log_model` pour le Pipeline
  entier) dans une expérience `fraud-detector` sur un serveur de tracking
  (`http://127.0.0.1:5000`). En sortie locale, un seul fichier :
  **`models/model.joblib`** — `models/model.pkl` et `models/scaler.pkl` du
  bloc 2 disparaissent.
- `scripts/register.py` — enregistre un run (`runs:/<RUN_ID>/model`) comme
  nouvelle version du modèle `fraud-detector` dans le registre.
- `scripts/promote.py` — pose l'alias `@production` sur une version choisie ;
  une promotion est une décision, elle se documente dans `docs/promotions.md`
  (voir plus bas, rempli avec les runs réellement mesurés dans ce dossier).
- `src/serve/app.py` — trois retouches, le reste (schémas Pydantic, endpoints
  `/predict`, `/batch`, `/feedback`) ne bouge pas :
  - le lifespan charge le Pipeline depuis le registre
    (`mlflow.sklearn.load_model("models:/fraud-detector@production")`) et,
    si le registre est injoignable, retombe sur le **même** Pipeline lu
    localement (`models/model.joblib`) ;
  - `ml["scaler"]` reste à `None` : le Pipeline s'étalonne lui-même,
    `score()` ne fait donc plus `ml["scaler"].transform(...)` ;
  - `/health` répond en plus `model_source` (`"registry"` ou `"local"`) et
    `model_version` (le numéro de version, ou `"local-joblib"`).
- `tests/test_api.py` — `test_no_skew_between_training_and_serving` compare
  désormais le score de l'API à celui du **Pipeline que l'API a elle-même
  chargé** (`ml["model"]`), calculé **dans** le bloc `with` puisque le
  lifespan vide `ml` à la sortie ; l'`import joblib`, devenu inutile,
  disparaît. `test_health` ne compare plus le JSON entier terme à terme
  (le numéro de version varie d'un run à l'autre) : il vérifie seulement
  `status` et `model_loaded`.
- `requirements.txt` — reçoit `matplotlib==3.9.2` (courbe précision-rappel)
  et `mlflow==2.22.0`. `pytest` et `httpx`, sortis au bloc 4, restent hors de
  ce fichier — voir § 3.
- `docs/promotions.md` — le journal des promotions, un paragraphe par
  décision (date, version, pourquoi, qui, comment revenir en arrière).

`src/train/evaluate.py` et `src/train/tune_threshold.py`, hérités du bloc 2,
**sont mis à jour à ce bloc**, à l'étape 4. Ils chargeaient
`models/model.pkl` et `models/scaler.pkl` en dur ; l'étape 2 ayant remplacé
ces deux fichiers par un `models/model.joblib` unique, ils s'arrêtaient sur
`FileNotFoundError`. Trois lignes deviennent deux dans chacun : le Pipeline
applique lui-même la mise à l'échelle, il n'y a plus de `scaler.transform()`
à écrire — donc plus d'oubli possible.

Le cours ne réparait pas ces deux scripts avant le 2026-07-29 : c'est ce
dépôt qui l'a fait apparaître, en rejouant chaque bloc dans un dossier
autoportant. La leçon est restée dans le cours, parce qu'elle vaut le
détour : changer le format d'un artefact casse ce qui le consomme, sans
prévenir et sans que personne y ait touché.

`scripts/__init__.py` **n'existe pas encore** : ce bloc invoque les deux
scripts par exécution directe (`python scripts/register.py`,
`python scripts/promote.py`), qui ne requiert pas que `scripts/` soit un
package. Le fichier `scripts/__init__.py` n'apparaît que dans l'extraction du
bloc 6 (`touch scripts/__init__.py   # declares scripts/ a package; it is
"python -m"...`), au moment où les scripts s'invoquent par
`python -m scripts.xxx` — l'ajouter ici aurait anticipé sur ce bloc sans
raison.

### 1. What this block adds

Until now, a training run was one terminal line and one file written:
no trace of what had been tried, nor of what was actually running in
production. This block logs every training run as an MLflow
experiment, and turns the served model into a **designated version**
of the registry, rather than "the last file written to disk".

- `src/train/train.py` — rewritten. The science hasn't changed since
  block 2 (stratified split, `class_weight`, cost in euros, same
  features), but the deliverable has: the scaler now goes **inside** a
  scikit-learn `Pipeline` with the classifier, and the whole thing is
  logged (`mlflow.log_params`, `mlflow.log_metrics`,
  `mlflow.log_artifact` for the precision-recall curve and the worst
  missed frauds, `mlflow.sklearn.log_model` for the entire Pipeline)
  into a `fraud-detector` experiment on a tracking server
  (`http://127.0.0.1:5000`). As local output, a single file:
  **`models/model.joblib`** — block 2's `models/model.pkl` and
  `models/scaler.pkl` disappear.
- `scripts/register.py` — registers a run (`runs:/<RUN_ID>/model`) as
  a new version of the `fraud-detector` model in the registry.
- `scripts/promote.py` — sets the `@production` alias on a chosen
  version; a promotion is a decision, and it gets documented in
  `docs/promotions.md` (see below, filled in with the runs actually
  measured in this folder).
- `src/serve/app.py` — three touch-ups, the rest (Pydantic schemas,
  `/predict`, `/batch`, `/feedback` endpoints) stays put:
  - the lifespan loads the Pipeline from the registry
    (`mlflow.sklearn.load_model("models:/fraud-detector@production")`)
    and, if the registry is unreachable, falls back to the **same**
    Pipeline read locally (`models/model.joblib`);
  - `ml["scaler"]` stays `None`: the Pipeline scales itself, so
    `score()` no longer does `ml["scaler"].transform(...)`;
  - `/health` additionally reports `model_source` (`"registry"` or
    `"local"`) and `model_version` (the version number, or
    `"local-joblib"`).
- `tests/test_api.py` — `test_no_skew_between_training_and_serving`
  now compares the API's score to that of the **Pipeline the API
  itself loaded** (`ml["model"]`), computed **inside** the `with`
  block since the lifespan empties `ml` on exit; the now-unneeded
  `import joblib` disappears. `test_health` no longer compares the
  whole JSON field by field (the version number varies from one run to
  the next): it only checks `status` and `model_loaded`.
- `requirements.txt` — gains `matplotlib==3.9.2` (precision-recall
  curve) and `mlflow==2.22.0`. `pytest` and `httpx`, dropped in block
  4, stay out of this file — see §3.
- `docs/promotions.md` — the promotions log, one paragraph per
  decision (date, version, why, who, how to roll back).

`src/train/evaluate.py` and `src/train/tune_threshold.py`, inherited
from block 2, **get updated in this block**, at step 4. They
hard-coded loading `models/model.pkl` and `models/scaler.pkl`; since
step 2 replaced those two files with a single `models/model.joblib`,
they stopped with a `FileNotFoundError`. Three lines become two in
each: the Pipeline applies the scaling itself, so there is no more
`scaler.transform()` to write — hence no more chance of forgetting it.

The course did not fix these two scripts before 2026-07-29: it was
this repository that surfaced it, by replaying every block in a
self-contained folder. The lesson stayed in the course, because it's
worth the detour: changing an artifact's format breaks whatever
consumes it, without warning and without anyone having touched it.

`scripts/__init__.py` **does not exist yet**: this block invokes the
two scripts by direct execution (`python scripts/register.py`,
`python scripts/promote.py`), which does not require `scripts/` to be
a package. The `scripts/__init__.py` file only appears in block 6's
excerpt (`touch scripts/__init__.py   # declares scripts/ a package;
it is "python -m"...`), at the point where the scripts are invoked via
`python -m scripts.xxx` — adding it here would have anticipated that
block for no reason.

## 2. Comment le lancer

`train.py` ne peut journaliser que si un serveur de tracking MLflow répond
sur l'adresse qu'il a en dur, `http://127.0.0.1:5000`. Contrairement aux
blocs précédents, `./setup.sh bloc-5` ne suffit donc **pas** seul : sa
dernière étape (`python -m src.train.train`) échoue si aucun serveur
n'écoute sur ce port.

```bash
cd ~/Mlops_Exercices_Dotika
./setup.sh bloc-5              # crée le venv, installe requirements.txt,
                                # dépose l'échantillon — échoue à l'entraînement
cd bloc-5
mkdir -p mlruns
source .venv/bin/activate
# terminal dédié, à garder ouvert toute la session (le cours le dit : "needed
# until the end of the week") :
mlflow server --host 0.0.0.0 --port 5000 \
  --backend-store-uri sqlite:///mlruns/mlflow.db
```

Puis, dans un second terminal (venv activé) :

```bash
cd ~/Mlops_Exercices_Dotika/bloc-5 && source .venv/bin/activate
python -m src.train.train
```

Port 5000 déjà pris ? Le site prévient : la cause la plus fréquente n'est
**pas** AirPlay, c'est le service `mlflow` du `docker-compose.yml` du bloc 4
resté levé — vérifier d'abord avec `docker ps` et, s'il y figure,
`docker compose down` depuis le dossier concerné. Ce n'est que si `docker ps`
ne montre rien, et seulement sur Mac, qu'AirPlay Receiver est en cause :
`lsof -i :5000` y montre alors `ControlCenter`, qui répond même à une requête
HTTP (`403`) sans qu'aucun vrai serveur MLflow ne tourne — piège silencieux,
la connexion ne semble pas refusée. Vérifié sur cette machine : `docker ps`
ne montrait rien, `ControlCenter` tenait bien le port.

En dernier recours, `--port 5001` — et alors partout, ou rien : la ligne
`mlflow server` **et** les trois adresses en dur du dossier
(`src/train/train.py`, `scripts/register.py`, `scripts/promote.py`) **et**
l'`export MLFLOW_TRACKING_URI` avant de lancer `uvicorn`. Le site documente
le symptôme d'un seul endroit oublié : pas d'erreur, juste un
`/health` qui répond `"model_source":"local"` alors que le serveur tourne —
l'API interrogeait la mauvaise adresse, en silence.

Enregistrer une version et la promouvoir (remplacer `RUN_ID` par un
identifiant copié dans l'interface — `mlflow ui` n'est utile qu'à ça, pas à
la vérification) :

```bash
python scripts/register.py RUN_ID    # un run quelconque -> version 1
python scripts/register.py RUN_ID    # le run retenu    -> version 2
python scripts/promote.py            # alias @production -> version 2
```

Lancer l'API contre le registre :

```bash
export MLFLOW_TRACKING_URI=http://127.0.0.1:5000   # le port choisi ci-dessus
uvicorn src.serve.app:app --port 8000
curl -s http://127.0.0.1:8000/health
```

### 2. How to run it

`train.py` can only log if an MLflow tracking server answers on the
address it has hard-coded, `http://127.0.0.1:5000`. Unlike the
previous blocks, `./setup.sh bloc-5` therefore is **not** enough on
its own: its last step (`python -m src.train.train`) fails if no
server is listening on that port.

```bash
cd ~/Mlops_Exercices_Dotika
./setup.sh bloc-5              # crée le venv, installe requirements.txt,
                                # dépose l'échantillon — échoue à l'entraînement
cd bloc-5
mkdir -p mlruns
source .venv/bin/activate
# terminal dédié, à garder ouvert toute la session (le cours le dit : "needed
# until the end of the week") :
mlflow server --host 0.0.0.0 --port 5000 \
  --backend-store-uri sqlite:///mlruns/mlflow.db
```

Then, in a second terminal (venv activated):

```bash
cd ~/Mlops_Exercices_Dotika/bloc-5 && source .venv/bin/activate
python -m src.train.train
```

Port 5000 already taken? The site warns: the most frequent cause is
**not** AirPlay, it's block 4's `docker-compose.yml` `mlflow` service
left running — check first with `docker ps` and, if it shows up
there, `docker compose down` from the folder concerned. It's only if
`docker ps` shows nothing, and only on a Mac, that AirPlay Receiver is
to blame: `lsof -i :5000` then shows `ControlCenter`, which answers
even an HTTP request (`403`) without any real MLflow server running —
a silent trap, the connection doesn't look refused. Verified on this
machine: `docker ps` showed nothing, `ControlCenter` was indeed
holding the port.

As a last resort, `--port 5001` — and then everywhere, or nowhere: the
`mlflow server` line **and** the folder's three hard-coded addresses
(`src/train/train.py`, `scripts/register.py`, `scripts/promote.py`)
**and** the `export MLFLOW_TRACKING_URI` before launching `uvicorn`.
The site documents the symptom of a single spot left behind: no
error, just a `/health` that answers `"model_source":"local"` while
the server is running — the API was silently querying the wrong
address.

Registering a version and promoting it (replace `RUN_ID` with an
identifier copied from the interface — `mlflow ui` is only useful for
that, not for verification):

```bash
python scripts/register.py RUN_ID    # un run quelconque -> version 1
python scripts/register.py RUN_ID    # le run retenu    -> version 2
python scripts/promote.py            # alias @production -> version 2
```

Launching the API against the registry:

```bash
export MLFLOW_TRACKING_URI=http://127.0.0.1:5000   # le port choisi ci-dessus
uvicorn src.serve.app:app --port 8000
curl -s http://127.0.0.1:8000/health
```

## 3. Ce qu'on doit voir

Le site l'annonce ainsi : l'entraînement journalise dans `mlruns/`, les
cinq tests passent, et `/health` dit d'où vient le modèle servi — registre
ou repli local — et quelle version.

Vérifié le 2026-07-28, sur ce dépôt (macOS arm64, Python 3.11, MLflow 2.22.0,
serveur de tracking basculé sur le port 5001 le temps de la vérification —
voir le piège du § 2 — puis les trois adresses en dur remises à `5000` avant
ce commit) :

```bash
python src/train/train.py --c 1.0 --class-weight balanced --threshold 0.5
python src/train/train.py --c 0.1 --class-weight balanced --threshold 0.3
python src/train/train.py --c 1.0 --class-weight none --threshold 0.5
```
```
pr_auc=0.7337  cost_eur=311
pr_auc=0.8956  cost_eur=555
pr_auc=0.7206  cost_eur=116
```

Chiffres mesurés sur `data/sample.csv` (l'échantillon de ce dépôt, pas le
dataset complet) : comme le rappelle `docs/runs.md`, ce ne sont pas les
chiffres du cours, qui portent sur les 284 807 lignes réelles.

`mlruns/mlflow.db` existe et porte les trois runs (params, métriques,
tags) — les artefacts binaires (courbe, modèle loggé) sont stockés par le
serveur MLflow 2.22 dans un dossier voisin, `mlartifacts/`, que ce serveur
crée de lui-même (`mlflow-artifacts:/<id>/<run_id>/artifacts`) :

```bash
ls -la mlruns/mlflow.db
```
```
-rw-r--r--  1 vous  staff  225280 28 juil. 22:34 mlruns/mlflow.db
```

Aucun `model.pkl` ne subsiste dans le code de ce dossier :

```bash
grep -rn "model\.pkl" src/train/train.py src/serve/app.py tests/test_api.py
# (rien)
ls models/
# model.joblib
```

Enregistrement et promotion — deux runs enregistrés, la version au coût
mesuré le plus bas promue en production (le coût en euros est la métrique de
décision du projet, voir `docs/cadrage.md` — pas le PR-AUC seul) :

```
registered: version 1     # run a7b5805978ac4a178f1fe76be2cf3d6f (baseline)
registered: version 2     # run 69b33162a2d441e7bdfd6ca3946b405b (coût: 116 EUR)
alias @production -> version 2
```

`/health`, registre joignable :

```bash
curl -s http://127.0.0.1:8000/health
```
```
{"status":"ok","model_loaded":true,"model_source":"registry","model_version":"2"}
```

Serveur de tracking arrêté, API relancée — le repli, exactement comme
l'annonce le site :

```bash
curl -s http://127.0.0.1:8000/health
```
```
{"status":"ok","model_loaded":true,"model_source":"local","model_version":"local-joblib"}
```
```
registry unavailable (... Connection refused ...), falling back to joblib
```

Serveur remis en route, API relancée — le registre revient :

```
{"status":"ok","model_loaded":true,"model_source":"registry","model_version":"2"}
```

Les cinq tests, dans les deux configurations (registre joignable ou non —
`test_no_skew_between_training_and_serving` compare toujours à ce que l'API
a réellement chargé, jamais à un fichier fixe) :

```bash
pip install pytest httpx   # absents de requirements.txt, voir § 1 et bloc 4
python -m pytest -q
```
```
5 passed
```

`requirements.txt` ne contient toujours pas `pytest` ni `httpx` (§1) : la
convention posée au bloc 4 continue — ce fichier liste ce que l'image sert
en production, pas les outils de développement. `./setup.sh bloc-5` ne les
installe donc pas ; l'énoncé ci-dessus est nécessaire pour rejouer la suite.

### 3. What you should see

The site puts it this way: training logs into `mlruns/`, the five
tests pass, and `/health` states where the served model comes from —
registry or local fallback — and which version.

Verified on 2026-07-28, on this repository (macOS arm64, Python 3.11,
MLflow 2.22.0, tracking server switched to port 5001 for the duration
of the verification — see the pitfall in §2 — then the three
hard-coded addresses reset to `5000` before this commit):

```bash
python src/train/train.py --c 1.0 --class-weight balanced --threshold 0.5
python src/train/train.py --c 0.1 --class-weight balanced --threshold 0.3
python src/train/train.py --c 1.0 --class-weight none --threshold 0.5
```
```
pr_auc=0.7337  cost_eur=311
pr_auc=0.8956  cost_eur=555
pr_auc=0.7206  cost_eur=116
```

Figures measured on `data/sample.csv` (this repository's sample, not
the full dataset): as `docs/runs.md` points out, these are not the
course's figures, which are based on the real 284,807 rows.

`mlruns/mlflow.db` exists and carries the three runs (params, metrics,
tags) — the binary artifacts (curve, logged model) are stored by
MLflow server 2.22 in a neighboring folder, `mlartifacts/`, which this
server creates on its own
(`mlflow-artifacts:/<id>/<run_id>/artifacts`):

```bash
ls -la mlruns/mlflow.db
```
```
-rw-r--r--  1 vous  staff  225280 28 juil. 22:34 mlruns/mlflow.db
```

No `model.pkl` remains in this folder's code:

```bash
grep -rn "model\.pkl" src/train/train.py src/serve/app.py tests/test_api.py
# (rien)
ls models/
# model.joblib
```

Registration and promotion — two runs registered, the version with
the lowest measured cost promoted to production (cost in euros is the
project's decision metric, see `docs/cadrage.md` — not PR-AUC alone):

```
registered: version 1     # run a7b5805978ac4a178f1fe76be2cf3d6f (baseline)
registered: version 2     # run 69b33162a2d441e7bdfd6ca3946b405b (coût: 116 EUR)
alias @production -> version 2
```

`/health`, registry reachable:

```bash
curl -s http://127.0.0.1:8000/health
```
```
{"status":"ok","model_loaded":true,"model_source":"registry","model_version":"2"}
```

Tracking server stopped, API restarted — the fallback, exactly as the
site announces:

```bash
curl -s http://127.0.0.1:8000/health
```
```
{"status":"ok","model_loaded":true,"model_source":"local","model_version":"local-joblib"}
```
```
registry unavailable (... Connection refused ...), falling back to joblib
```

Server brought back up, API restarted — the registry returns:

```
{"status":"ok","model_loaded":true,"model_source":"registry","model_version":"2"}
```

The five tests, in both configurations (registry reachable or not —
`test_no_skew_between_training_and_serving` always compares against
what the API actually loaded, never against a fixed file):

```bash
pip install pytest httpx   # absents de requirements.txt, voir § 1 et bloc 4
python -m pytest -q
```
```
5 passed
```

`requirements.txt` still does not contain `pytest` or `httpx` (§1):
the convention set in block 4 continues — this file lists what the
image serves in production, not the development tools.
`./setup.sh bloc-5` therefore does not install them; the command
above is necessary to replay the test suite.

## 4. Le README du projet

Rien ne change ici depuis le bloc 1 : l'extraction du site ne touche pas au
`README.md` du projet `fraud-detection` à ce bloc. Il contient encore
exactement ceci :

```
# fraud-detection
```

### 4. The project's README

Nothing changes here since block 1: the site's extraction does not
touch the `fraud-detection` project's `README.md` at this block. It
still contains exactly this:

```
# fraud-detection
```
