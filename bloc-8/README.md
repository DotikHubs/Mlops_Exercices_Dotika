# Bloc 8 — l'assemblage

## 1. Ce que ce bloc ajoute

Jusqu'ici, chaque brique a fait ses preuves séparément : l'API répond
(bloc 3), l'image se construit (bloc 4), MLflow trace (bloc 5), la CI est
verte (bloc 6), le cluster tient la charge (bloc 7). Rien de tout cela ne
dit que l'ensemble marche : ce bloc vérifie les **jointures**, les fils
tendus entre deux briques voisines — commit → CI, image construite →
image déployée, alias `@production` → modèle réellement servi, trafic →
dashboard qui bouge, dérive de sortie → vigie qui l'attrape — et rejoue le
tout comme un scénario de démonstration, plus une revue croisée entre
deux dépôts.

- `docs/assemblage.md` — le journal des six jointures. Le site le crée
  par `printf '# Assemblage — preuves\n\n' > docs/assemblage.md` (étape 1)
  puis demande de **coller la sortie de chaque commande** au fil des six
  jointures, avant de commiter à l'étape 9. Les six jointures (CI qui
  s'allume sur un commit vide, image taguée sur GHCR, cluster qui déploie
  le canari, API qui sert `models:/fraud-detector@production`,
  `/metrics` scrappé par Prometheus, vigie de drift) exigent toutes un
  cluster `kind` vivant, un registre GHCR joignable et une CI qui
  s'exécute réellement sur GitHub — rien de tout cela n'a été monté pour
  préparer ce dépôt (même décision qu'au bloc 7, § 3). Le fichier commité
  ici porte donc uniquement l'en-tête que produit l'étape 1, sans preuve
  collée : inventer les six sorties reviendrait à inventer un cluster qui
  n'existe pas.
- `docs/demo_script.md` — le déroulé minuté en cinq minutes (étape 8),
  recopié mot pour mot depuis le heredoc du site : la remise à zéro avant
  de commencer (relire `THRESHOLD`, viser l'**autre** valeur, vérifier le
  tunnel avant de le croire), puis les quatre minutes commit → chaîne →
  preuve → tableau de bord, et un plan de secours.
- `docs/review_grid.md` — la grille de revue croisée (étape 9), cinq
  critères (reproductibilité, tests, clarté, gouvernance, observabilité)
  notés sur 5 avec preuve à l'appui, et un verdict à déposer comme issue
  sur le dépôt du binôme relu. Recopiée telle quelle ; les champs
  Reviewed repo / Reviewers / Date / scores restent vides, comme le
  gabarit du site — ce n'est pas à ce dépôt de préremplir une revue qui
  n'a pas eu lieu.
- `scripts/check_drift.py` et `k8s/deployment-canary.yaml` : le site les
  **rejoue** à l'identique aux jointures 3 et 6 (« Rejoue le script du
  bloc 7 », `kubectl apply -f k8s/deployment-canary.yaml`) — `diff`
  confirme qu'aucun des deux fichiers ne change au bloc 8. La liste de
  départ de cette tâche supposait des retouches ; il n'y en a pas, et ce
  dépôt ne les invente pas.
- L'étape 7 (le test de bout en bout scénarisé) modifie `THRESHOLD` dans
  `src/serve/app.py` par un `sed` **en direct**, pour la durée de la
  démo, puis le commite comme une expérience (`experiment: alert
  threshold at $NEW`) : c'est un geste de présentation face à un cluster
  réel, pas un état permanent du dépôt. `THRESHOLD` reste donc à `0.99`
  ici, la valeur du bloc 2 — la retoucher sans dérouler la démo aurait
  inventé un flip qui n'a pas eu lieu.

### 1. What this block adds

So far, each brick has proven itself separately: the API responds
(block 3), the image builds (block 4), MLflow logs runs (block 5), CI is
green (block 6), the cluster holds up under load (block 7). None of that
says the whole thing works: this block checks the **joints**, the
threads stretched between two neighbouring bricks — commit → CI, image
built → image deployed, `@production` alias → model actually served,
traffic → dashboard that moves, output drift → watchtower that catches
it — and replays the whole thing as a demonstration scenario, plus a
cross review between two repositories.

- `docs/assemblage.md` — the log of the six joints. The site creates it
  with `printf '# Assemblage — preuves\n\n' > docs/assemblage.md` (step 1)
  then asks you to **paste the output of each command** as you go
  through the six joints, before committing at step 9. All six joints
  (CI lighting up on an empty commit, image tagged on GHCR, cluster
  deploying the canary, API serving `models:/fraud-detector@production`,
  `/metrics` scraped by Prometheus, drift watchtower) all require a live
  `kind` cluster, a reachable GHCR registry, and CI actually running on
  GitHub — none of that was set up to prepare this repository (same
  call as in block 7, § 3). The file committed here therefore carries
  only the header that step 1 produces, with no proof pasted in:
  inventing the six outputs would mean inventing a cluster that doesn't
  exist.
- `docs/demo_script.md` — the five-minute, minute-by-minute script
  (step 8), copied word for word from the site's heredoc: resetting the
  stage before starting (re-reading `THRESHOLD`, aiming for the
  **other** value, checking the tunnel before trusting it), then the
  four minutes commit → pipeline → proof → dashboard, and a fallback
  plan.
- `docs/review_grid.md` — the cross-review grid (step 9), five criteria
  (reproducibility, tests, clarity, governance, observability) scored
  out of 5 with supporting evidence, and a verdict to file as an issue
  on the reviewed pair's repository. Copied as is; the Reviewed repo /
  Reviewers / Date / scores fields stay empty, like the site's template
  — it isn't this repository's place to pre-fill a review that never
  happened.
- `scripts/check_drift.py` and `k8s/deployment-canary.yaml`: the site
  **replays** them unchanged at joints 3 and 6 ("Replay the block 7
  script", `kubectl apply -f k8s/deployment-canary.yaml`) — `diff`
  confirms neither file changes in block 8. This task's starting
  checklist assumed edits; there are none, and this repository doesn't
  invent any.
- Step 7 (the scripted end-to-end test) edits `THRESHOLD` in
  `src/serve/app.py` with a **live** `sed`, for the duration of the
  demo, then commits it as an experiment (`experiment: alert threshold
  at $NEW`): it's a presentation gesture in front of a real cluster, not
  a permanent state of the repository. `THRESHOLD` therefore stays at
  `0.99` here, the block 2 value — changing it without running the demo
  would have invented a flip that never happened.

## 2. Comment le lancer

```bash
cd ~/Mlops_Exercices_Dotika
./setup.sh bloc-8
```

Comme depuis le bloc 5, la dernière étape de `setup.sh`
(`python -m src.train.train`) échoue si rien n'écoute sur
`http://127.0.0.1:5000` — hérité, pas introduit par ce bloc. `setup.sh`
crée quand même le venv et installe `requirements.txt` avant d'échouer
sur cette dernière étape.

Comme depuis le bloc 6, `data/` est vide à ce stade dans ce dépôt
d'exercices : `data/sample.csv` n'est versionné **qu'à la racine**, et le
`.gitignore` racine exclut ses copies dans les dossiers de bloc. Pour
rejouer les vérifications ci-dessous, il faut le reconstituer localement
(jamais commité depuis `bloc-8/`) :

```bash
cd bloc-8 && source .venv/bin/activate
cp ../data/sample.csv data/sample.csv        # échantillon du socle, jamais commité ici
python -m scripts.make_ci_model               # le modèle-témoin que /health charge en fallback
pip install pytest ruff==0.16.0 httpx          # absents de requirements.txt depuis le bloc 4/6
ruff check src scripts
pytest -q
```

Pour le capteur de drift (dépendance de développement, absente de
`requirements.txt` comme `pytest`/`ruff`/`httpx`) :

```bash
pip install scipy
python -m scripts.check_drift
```

Sans cluster, cette dernière commande n'a rien à comparer — voir § 3
pour ce qu'elle affiche et pourquoi c'est le comportement attendu ici.

Les six jointures (commit → CI, image → GHCR, cluster → canari,
`/health` → alias `@production`, `/metrics` → Prometheus) se rejouent
avec les briques montées au fil des blocs : le cluster `kind` du bloc 7,
la chaîne d'intégration du bloc 6 qui pousse sur GHCR, et le serveur
MLflow du bloc 5. C'est le fil rouge bout à bout.

### 2. How to run it

```bash
cd ~/Mlops_Exercices_Dotika
./setup.sh bloc-8
```

As since block 5, `setup.sh`'s last step (`python -m src.train.train`)
fails if nothing is listening on `http://127.0.0.1:5000` — inherited,
not introduced by this block. `setup.sh` still creates the venv and
installs `requirements.txt` before failing on that last step.

As since block 6, `data/` is empty at this stage in this exercises
repository: `data/sample.csv` is only version-controlled **at the
root**, and the root `.gitignore` excludes its copies in the block
folders. To replay the checks below, it has to be rebuilt locally
(never committed from `bloc-8/`):

```bash
cd bloc-8 && source .venv/bin/activate
cp ../data/sample.csv data/sample.csv        # base sample, never committed here
python -m scripts.make_ci_model               # the fixture model /health loads as a fallback
pip install pytest ruff==0.16.0 httpx          # missing from requirements.txt since block 4/6
ruff check src scripts
pytest -q
```

For the drift sensor (a development dependency, absent from
`requirements.txt` like `pytest`/`ruff`/`httpx`):

```bash
pip install scipy
python -m scripts.check_drift
```

Without a cluster, this last command has nothing to compare against —
see § 3 for what it prints and why that's the expected behaviour here.

The six joints (commit → CI, image → GHCR, cluster → canary, `/health`
→ `@production` alias, `/metrics` → Prometheus) get replayed with the
bricks set up across the blocks: block 7's `kind` cluster, block 6's
integration pipeline that pushes to GHCR, and block 5's MLflow server.
That's the thread project, end to end.

## 3. Ce qu'on doit voir

Vérifié le 2026-07-28, sur ce dépôt (macOS arm64, Python 3.11 dans le
venv du bloc, `data/sample.csv` recopié depuis la racine du dépôt).

```
ruff check src scripts
```
```
All checks passed!
```

```
pytest -q
```
```
5 passed, 15 warnings in 1.28s
```

```
python -m scripts.check_drift
```
```
missing file: data/reference_scores.json
```
Code de sortie 2. C'est le comportement attendu, pas une panne : le site
place cette vigie sur des scores de **prédiction** collectés en continu
sur un service qui tourne (jointure 6), pas sur une donnée d'entrée
committable. `data/reference_scores.json` et `data/recent_scores.json`
n'existent que si le lab du bloc 7 a effectivement tourné sur un cluster
et y a accumulé des verdicts — ce que ce dépôt n'a pas fait, par
construction (§ 1, et déjà documenté par `bloc-7/README.md` § 3 : aucun
cluster n'a été monté pour le préparer). Le script le dit proprement,
sans traceback, et s'arrête au bon endroit : c'est exactement ce qu'on
attend d'une vigie à qui il manque sa matière première.

Ce dossier est l'état de fin de parcours du fil rouge : les huit blocs
assemblés, testés et lintés. La preuve d'assemblage, elle, se fabrique en
exécutant les six jointures sur le cluster du bloc 7 — un dossier ne
prouve pas un déploiement, et c'est tout l'objet de la démonstration
finale que `docs/demo_script.md` met en scène.

### 3. What you should see

Verified on 2026-07-28, on this repository (macOS arm64, Python 3.11 in
the block's venv, `data/sample.csv` copied from the repository root).

```
ruff check src scripts
```
```
All checks passed!
```

```
pytest -q
```
```
5 passed, 15 warnings in 1.28s
```

```
python -m scripts.check_drift
```
```
missing file: data/reference_scores.json
```
Exit code 2. That's the expected behaviour, not a failure: the site
points this watchtower at **prediction** scores collected continuously
from a running service (joint 6), not at a committable input file.
`data/reference_scores.json` and `data/recent_scores.json` only exist
if block 7's lab actually ran on a cluster and accumulated verdicts
there — which this repository hasn't done, by design (§ 1, and already
documented in `bloc-7/README.md` § 3: no cluster was set up to prepare
it). The script says so cleanly, with no traceback, and stops at the
right place: exactly what you'd expect from a watchtower missing its
raw material.

This folder is the thread project's end-of-run state: the eight blocks
assembled, tested and linted. The assembly proof itself is built by
running the six joints on block 7's cluster — a folder doesn't prove a
deployment, and that's the whole point of the final demonstration that
`docs/demo_script.md` stages.

## 4. Le README du projet

Rien ne change ici depuis le bloc 6 : l'extraction du site ne touche pas
au `README.md` du projet `fraud-detection` à ce bloc. Il contient encore
exactement ceci :

```
# fraud-detection
MLOps training project - real-time card fraud detection.
```

### 4. The project's README

Nothing changes here since block 6: the site's extraction doesn't touch
the `fraud-detection` project's `README.md` at this block. It still
contains exactly this:

```
# fraud-detection
MLOps training project - real-time card fraud detection.
```
