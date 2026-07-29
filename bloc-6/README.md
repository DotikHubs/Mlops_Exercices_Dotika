# Bloc 6 — la CI

## 1. Ce que ce bloc ajoute

Jusqu'ici, la qualité du projet tenait à ce que chacun voulait bien vérifier
sur son poste avant de pousser : rien n'empêchait un `git push` avec un lint
qui hurle, un test rouge ou un modèle dégradé. Ce bloc transforme ces
vérifications à la main en une barrière automatique, sur GitHub, que
personne ne peut contourner — quatre jobs, dont trois doivent être verts
avant que le quatrième construise et publie l'image.

- `.github/workflows/ci.yml` — le workflow, quatre jobs :
  - `lint-test` : installe `requirements.txt` (le contrat de dépendances du
    bloc 5) plus les outils de test, `ruff check src scripts`, puis
    `python -m scripts.make_ci_model` juste avant `pytest` — nécessaire
    puisque `models/` n'est **pas** versionné et qu'aucun serveur MLflow ne
    tourne sur le runner : sans ce modèle-témoin, les tests du bloc 3
    chargeraient un fichier introuvable ;
  - `data-validation` : `python scripts/validate_data.py data/sample.csv` ;
  - `model-gate` : `python -m scripts.gate` (installe `requirements.txt`
    en entier — `gate.py` importe `src.train.train`) ;
  - `build-push` : ne se lance que si les trois précédents passent
    (`needs: [...]`). Reconstruit lui aussi le modèle-témoin (même raison :
    le `COPY` du `Dockerfile` du bloc 4 attend un `models/` qui n'existe
    pas dans le dépôt), puis pousse l'image sur `ghcr.io`. Deux pièges du
    site à retenir tels quels : le nom d'image OCI doit être en minuscules
    (`${GITHUB_REPOSITORY,,}` — un compte comme `DotikHubs` casse le build
    sans cette étape) et le build reste `amd64` uniquement (runner et VM
    Linux du cours sont tous deux `amd64`).
  - la ligne qui compte, contrôle non négociable de cette tâche :
    ```
    - run: pip install -r requirements.txt pytest ruff==0.16.0 httpx   # pinned: an unpinned linter changes rules on its own
    ```
    `ruff==0.16.0` est épinglé, avec le commentaire du cours. Un dépôt de
    référence externe à ce cours porte encore une ligne `ruff` nue — c'est
    précisément la version que ce bloc apprend à ne pas écrire : un linter
    non épinglé change de règles tout seul, un jour donné, sur du code qui
    n'a pas bougé.
- `scripts/__init__.py` — déclare `scripts/` comme un package. Les scripts
  s'invoquent désormais par `python -m scripts.xxx`, qui met le dossier
  racine du bloc sur `sys.path` (ce que `python scripts/xxx.py` ne fait
  pas) — c'est ce qui permet à `make_ci_model.py` et `gate.py` d'importer
  `src.train.train`.
- `scripts/make_sample.py` — dérive un échantillon stratifié de 20 000
  lignes depuis `data/creditcard.csv` (`train_size=20000`,
  `stratify=df["Class"]`, `random_state=42`) et l'écrit dans
  `data/sample.csv`, le fichier que la CI committe et relit.
- `scripts/make_ci_model.py` — reconstruit, à partir de cet échantillon
  commité, un Pipeline scikit-learn jetable (`StandardScaler` +
  `LogisticRegression`) pour que les tests API du bloc 3 aient un modèle à
  charger sur le runner.
- `scripts/validate_data.py` — vérifie le schéma (31 colonnes attendues),
  l'absence de `NaN`, `Amount >= 0`, `Class` binaire, et un taux de fraude
  dans `[0,05 % ; 1 %]` — trois vérifications qu'aucun test unitaire ne
  couvrait avant ce bloc.
- `scripts/gate.py` — le gate qualité : réentraîne le challenger (les
  **mêmes** features que la production, via `add_features` du bloc 2) sur
  l'échantillon, en validation croisée à 5 plis (pas un split unique : sur
  un échantillon à 0,17 % de fraudes, un split isole une poignée de cas
  positifs et la PR-AUC ne veut plus rien dire), et bloque si sa PR-AUC
  moyenne descend de plus de `EPSILON = 0.02` sous le champion inscrit dans
  `metrics/baseline.json`. Détail qui compte : la comparaison s'écrit
  `not (pr_auc >= baseline - EPSILON)`, pas `pr_auc < baseline - EPSILON` —
  un `NaN` échoue toute comparaison, donc `nan < x` vaudrait `False` et
  laisserait passer un entraînement cassé.
- `metrics/baseline.json` — le champion à battre. Valeur plancher de départ
  (`0.60`), explicitement documentée comme telle dans son propre champ
  `reason` — pas le seuil calé sur le dataset complet du bloc 2.
- `docs/model_card.md` — une page Markdown (données, métriques, limites,
  usage prévu, contact) que GitHub rend directement en page formatée : pas
  d'outil, pas de portail, la doc suit le code dans le même flux de commit.
- `.gitignore` — réécrit en entier (un seul `>`, pas un `>>` : l'ancienne
  ligne `/data/` du bloc 1 doit disparaître, git ne sachant pas
  ré-inclure un fichier d'un répertoire ignoré) : `data/*` puis
  `!data/sample.csv` — tout `data/` reste ignoré sauf l'échantillon commité.
  Réserve : cette réécriture, littéralement celle du site, ne réinscrit pas
  `mlartifacts/` (ajouté au bloc 5 pour le serveur MLflow local). Sans
  conséquence ici — aucun script de ce bloc n'appelle MLflow — mais à
  surveiller si ce dossier reprenait un entraînement journalisé.

`requirements.txt` ne change pas à ce bloc : `pytest`, `ruff==0.16.0` et
`httpx` restent hors de ce fichier, comme depuis le bloc 4 — ce sont des
outils de développement/CI, pas des dépendances servies par l'image.

### 1. What this block adds

Until now, the project's quality depended on whoever pushed bothering to
check things on their own machine first: nothing stopped a `git push` with
a screaming lint, a red test, or a degraded model. This block turns those
manual checks into an automatic gate on GitHub that no one can bypass —
four jobs, three of which must be green before the fourth builds and
publishes the image.

- `.github/workflows/ci.yml` — the workflow, four jobs:
  - `lint-test`: installs `requirements.txt` (block 5's dependency
    contract) plus the test tools, `ruff check src scripts`, then
    `python -m scripts.make_ci_model` right before `pytest` — needed
    because `models/` is **not** versioned and no MLflow server runs on
    the runner: without this fixture model, block 3's tests would try to
    load a file that doesn't exist;
  - `data-validation`: `python scripts/validate_data.py data/sample.csv`;
  - `model-gate`: `python -m scripts.gate` (installs `requirements.txt`
    in full — `gate.py` imports `src.train.train`);
  - `build-push`: only runs if the three previous jobs pass
    (`needs: [...]`). It also rebuilds the fixture model (same reason:
    block 4's `Dockerfile` `COPY` expects a `models/` that doesn't exist
    in the repo), then pushes the image to `ghcr.io`. Two pitfalls from
    the site worth keeping verbatim: the OCI image name must be lowercase
    (`${GITHUB_REPOSITORY,,}` — an account like `DotikHubs` breaks the
    build without this step) and the build stays `amd64`-only (both the
    runner and the course's Linux VM are `amd64`).
  - the line that matters, this task's non-negotiable check:
    ```
    - run: pip install -r requirements.txt pytest ruff==0.16.0 httpx   # pinned: an unpinned linter changes rules on its own
    ```
    `ruff==0.16.0` is pinned, with the course's own comment. An external
    reference repository outside this course still carries a bare `ruff`
    line — that is exactly the version this block teaches you not to
    write: an unpinned linter changes its own rules, on a given day, on
    code that hasn't moved.
- `scripts/__init__.py` — declares `scripts/` as a package. Scripts are
  now invoked as `python -m scripts.xxx`, which puts the block's root
  folder on `sys.path` (something `python scripts/xxx.py` doesn't do) —
  that's what lets `make_ci_model.py` and `gate.py` import
  `src.train.train`.
- `scripts/make_sample.py` — derives a stratified sample of 20,000 rows
  from `data/creditcard.csv` (`train_size=20000`, `stratify=df["Class"]`,
  `random_state=42`) and writes it to `data/sample.csv`, the file CI
  commits and reads back.
- `scripts/make_ci_model.py` — rebuilds, from that committed sample, a
  throwaway scikit-learn Pipeline (`StandardScaler` + `LogisticRegression`)
  so block 3's API tests have a model to load on the runner.
- `scripts/validate_data.py` — checks the schema (31 expected columns),
  the absence of `NaN`, `Amount >= 0`, binary `Class`, and a fraud rate
  within `[0.05%; 1%]` — three checks that no unit test covered before
  this block.
- `scripts/gate.py` — the quality gate: retrains the challenger (the
  **same** features as production, via block 2's `add_features`) on the
  sample, with 5-fold cross-validation (not a single split: on a sample
  at 0.17% fraud, a split isolates a handful of positive cases and PR-AUC
  stops meaning anything), and blocks if its mean PR-AUC drops more than
  `EPSILON = 0.02` below the champion recorded in `metrics/baseline.json`.
  A detail that matters: the comparison is written
  `not (pr_auc >= baseline - EPSILON)`, not `pr_auc < baseline - EPSILON`
  — a `NaN` fails every comparison, so `nan < x` would evaluate to `False`
  and let a broken training run through.
- `metrics/baseline.json` — the champion to beat. A starting floor value
  (`0.60`), explicitly documented as such in its own `reason` field — not
  the threshold calibrated on block 2's full dataset.
- `docs/model_card.md` — a Markdown page (data, metrics, limitations,
  intended use, contact) that GitHub renders straight into a formatted
  page: no tool, no portal, the documentation follows the code in the
  same commit flow.
- `.gitignore` — rewritten in full (a single `>`, not `>>`: block 1's old
  `/data/` line has to go, since git can't re-include a file from an
  ignored directory): `data/*` then `!data/sample.csv` — everything under
  `data/` stays ignored except the committed sample. A reservation: this
  rewrite, taken verbatim from the site, doesn't re-add `mlartifacts/`
  (added in block 5 for the local MLflow server). No consequence here —
  no script in this block calls MLflow — but worth watching if this
  folder ever resumed logging a training run.

`requirements.txt` doesn't change in this block: `pytest`, `ruff==0.16.0`,
and `httpx` stay out of this file, as they have since block 4 — these are
development/CI tools, not dependencies served by the image.

## 2. Comment le lancer

```bash
cd ~/Mlops_Exercices_Dotika
./setup.sh bloc-6
```

Comme au bloc 5, la dernière étape de `setup.sh` (`python -m src.train.train`)
échoue si rien n'écoute sur `http://127.0.0.1:5000` — c'est hérité, pas
introduit par ce bloc. Vérifié sur cette machine : le port était de nouveau
tenu par `ControlCenter` (AirPlay Receiver, macOS), qui répond `403` à la
requête MLflow sans qu'aucun vrai serveur ne tourne — le piège que
`bloc-5/README.md` documente déjà. `setup.sh` crée quand même le venv et
installe `requirements.txt` avant d'échouer sur cette dernière étape ; le
reste de la chaîne n'en dépend pas.

```bash
cd bloc-6 && source .venv/bin/activate
pip install pytest ruff==0.16.0 httpx
```

Ici, une différence avec un vrai dépôt `fraud-detection` : sur son propre
dépôt, l'apprenant a déjà `data/creditcard.csv` (le dataset complet, jamais
committé mais présent localement depuis le bloc 2) et peut lancer directement
`python scripts/make_sample.py`. Dans ce dépôt d'exercices, `data/` est vide
à ce stade — `data/sample.csv` est déjà versionné une seule fois **à la
racine** du dépôt, et le `.gitignore` racine exclut ses copies dans les
dossiers de bloc. Pour rejouer la chaîne telle que la CI l'exécute, il faut
donc reconstituer l'échantillon localement (jamais commité depuis
`bloc-6/`) :

```bash
cp ~/creditcard.csv data/creditcard.csv     # le dataset complet fourni avec la formation
python scripts/make_sample.py
ruff check src scripts
python -m scripts.make_ci_model
pytest -q
python -m scripts.validate_data
python -m scripts.gate
```

### 2. How to run it

```bash
cd ~/Mlops_Exercices_Dotika
./setup.sh bloc-6
```

As in block 5, `setup.sh`'s last step (`python -m src.train.train`) fails
if nothing is listening on `http://127.0.0.1:5000` — that's inherited, not
introduced by this block. Verified on this machine: the port was once
again held by `ControlCenter` (AirPlay Receiver, macOS), which answers the
MLflow request with `403` without any real server running — the pitfall
`bloc-5/README.md` already documents. `setup.sh` still creates the venv
and installs `requirements.txt` before failing on this last step; the rest
of the pipeline doesn't depend on it.

```bash
cd bloc-6 && source .venv/bin/activate
pip install pytest ruff==0.16.0 httpx
```

Here's a difference from a real `fraud-detection` repository: on their own
repo, the learner already has `data/creditcard.csv` (the full dataset,
never committed but present locally since block 2) and can run
`python scripts/make_sample.py` directly. In this exercises repository,
`data/` is empty at this stage — `data/sample.csv` is already versioned
once, **at the repository root**, and the root `.gitignore` excludes its
copies inside the block folders. To replay the pipeline the way CI runs
it, you therefore need to rebuild the sample locally (never committed
from `bloc-6/`):

```bash
cp ~/creditcard.csv data/creditcard.csv     # le dataset complet fourni avec la formation
python scripts/make_sample.py
ruff check src scripts
python -m scripts.make_ci_model
pytest -q
python -m scripts.validate_data
python -m scripts.gate
```

## 3. Ce qu'on doit voir

Vérifié le 2026-07-28, sur ce dépôt (macOS arm64, Python 3.11, ruff 0.16.0),
`data/sample.csv` régénéré depuis le dataset complet réel
(`~/Downloads/creditcard.csv`, 284 807 lignes) — et confirmé **strictement
identique** au `data/sample.csv` déjà versionné à la racine du dépôt (`diff`
vide), ce qui justifie de ne pas le dupliquer dans `bloc-6/` :

```
ruff check src scripts
```
```
All checks passed!
```

```
python -m scripts.make_ci_model
```
```
CI fixture model written: 32 features
```
Neuf lignes de `RuntimeWarning` (`divide by zero encountered in matmul`,
`overflow encountered in matmul`, `invalid value encountered in matmul`,
`_linear_loss.py`) précèdent ce message. Comme documenté dans
`bloc-2/README.md` : un artefact des wheels numpy 2.1.x sur Apple Silicon
(Accelerate), sans effet sur le résultat, absent sur Ubuntu/WSL2 — rien à
corriger.

```
pytest -q
```
```
5 passed, 15 warnings in 1.43s
```

```
python -m scripts.validate_data
```
```
data OK: 20000 rows, fraud rate 0.1750%
```

```
python -m scripts.gate
```
```
challenger pr_auc=0.7700  baseline=0.6000  epsilon=0.02
GATE PASSED
```
`pr_auc=0.7700` correspond exactement à la valeur que le site annonce pour
ce même échantillon de 20 000 lignes (« mesuré à 0,77 »). Le gate passe
largement : `metrics/baseline.json` porte encore la valeur plancher `0.60`
telle qu'écrite par le cours (le champ `reason` le dit : « replace with your
first local gate run »), pas le seuil calé sur le dataset complet du bloc 2
— le seuil n'a **pas** été relevé à `0.77` dans ce dossier, pour rester
fidèle au fichier tel que le site le fait écrire. Un gate qui refuserait
faute de fraude suffisante dans un pli de validation croisée était possible
(l'échantillon ne compte que 35 fraudes au total) ; ce n'est pas ce qui
s'est produit ici. Aucun seuil ni code de `gate.py` n'a été modifié pour
obtenir ce résultat.

Contrôle du linter épinglé :
```
grep -n "ruff" .github/workflows/ci.yml
```
```
      - run: pip install -r requirements.txt pytest ruff==0.16.0 httpx   # pinned: an unpinned linter changes rules on its own
      - run: ruff check src scripts
```

Le workflow livré ici **ne s'exécute pas** : GitHub ne lit les workflows
qu'à la racine d'un dépôt, et celui-ci vit sous `bloc-6/.github/workflows/`.
Rien n'existe à la racine de ce dépôt d'exercices (`ls .github` y répond
« aucun fichier de ce type ») — ce `ci.yml` est un contenu pédagogique, à
lire, pas à faire tourner ; la chaîne réelle de l'apprenant tourne sur son
propre dépôt `fraud-detection`.

### 3. What you should see

Verified on 2026-07-28, on this repository (macOS arm64, Python 3.11, ruff
0.16.0), `data/sample.csv` regenerated from the real full dataset
(`~/Downloads/creditcard.csv`, 284,807 rows) — and confirmed **strictly
identical** to the `data/sample.csv` already versioned at the repository
root (empty `diff`), which is why it isn't duplicated inside `bloc-6/`:

```
ruff check src scripts
```
```
All checks passed!
```

```
python -m scripts.make_ci_model
```
```
CI fixture model written: 32 features
```
Nine lines of `RuntimeWarning` (`divide by zero encountered in matmul`,
`overflow encountered in matmul`, `invalid value encountered in matmul`,
`_linear_loss.py`) precede this message. As documented in
`bloc-2/README.md`: an artifact of the numpy 2.1.x wheels on Apple Silicon
(Accelerate), with no effect on the result, absent on Ubuntu/WSL2 —
nothing to fix.

```
pytest -q
```
```
5 passed, 15 warnings in 1.43s
```

```
python -m scripts.validate_data
```
```
data OK: 20000 rows, fraud rate 0.1750%
```

```
python -m scripts.gate
```
```
challenger pr_auc=0.7700  baseline=0.6000  epsilon=0.02
GATE PASSED
```
`pr_auc=0.7700` matches exactly the value the site announces for this same
20,000-row sample ("measured at 0.77"). The gate passes comfortably:
`metrics/baseline.json` still holds the starting floor value `0.60` as
written by the course (the `reason` field says so: "replace with your
first local gate run"), not the threshold calibrated on block 2's full
dataset — the threshold was **not** raised to `0.77` in this folder, to
stay faithful to the file as the site has you write it. A gate refusing
for lack of enough fraud cases in a cross-validation fold was possible
(the sample only has 35 fraud cases in total); that is not what happened
here. Neither the threshold nor `gate.py`'s code was changed to get this
result.

Checking the pinned linter:
```
grep -n "ruff" .github/workflows/ci.yml
```
```
      - run: pip install -r requirements.txt pytest ruff==0.16.0 httpx   # pinned: an unpinned linter changes rules on its own
      - run: ruff check src scripts
```

The workflow shipped here **does not run**: GitHub only reads workflows
at a repository's root, and this one lives under
`bloc-6/.github/workflows/`. Nothing exists at this exercises repository's
root (`ls .github` answers "No such file or directory" there) — this
`ci.yml` is teaching content, meant to be read, not run; the learner's
real pipeline runs on their own `fraud-detection` repository.

## 4. Le README du projet

Il change à ce bloc — la seule modification que l'extraction du site lui
apporte, via l'exercice lazygit (étape 5, `printf` suivi d'un commit fait
au clavier dans l'interface de lazygit plutôt qu'en ligne de commande). Il
contient désormais :

```
# fraud-detection
MLOps training project - real-time card fraud detection.
```

### 4. The project's README

It changes in this block — the only change the site's extraction makes to
it, via the lazygit exercise (step 5, a `printf` followed by a commit made
by hand in the lazygit interface rather than on the command line). It now
contains:

```
# fraud-detection
MLOps training project - real-time card fraud detection.
```
