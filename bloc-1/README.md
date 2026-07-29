# Bloc 1 — le squelette

## 1. Ce que ce bloc met en place

Le tout premier état du fil rouge, avant la moindre ligne de code métier :
l'ossature du dépôt `fraud-detection` telle que le bloc 1 la laisse sur le
disque de l'apprenant.

- `src/`, `src/data/`, `src/train/`, `src/serve/` — les paquets Python du
  projet, vides pour l'instant (chacun avec son `__init__.py`).
- `tests/` — vide lui aussi, avec son `__init__.py`.
- `notebooks/` — vide, présent via `.gitkeep`.
- `docs/cadrage.md` — le livrable de la mission (objectif, métriques,
  contraintes). Le fichier ici est un **exemple**, pas un corrigé : la
  première ligne du fichier le rappelle.
- `.gitignore` — celui du projet de l'apprenant (`fraud-detection`), distinct
  du `.gitignore` de ce dépôt d'exercices. Il exclut déjà `.venv/`, les
  modèles et le dataset.

Sur les six étapes du bloc, deux ne laissent aucun fichier et n'ont donc pas
de trace ici : choisir sa machine (`uname -a`, ou l'installation WSL) et
installer Python 3.11 / Git. Une troisième — `git init` et le premier commit
— ne laisse pas de fichier non plus : c'est un historique Git propre à
`fraud-detection`, pas un fichier à copier dans ce dossier. Le dataset
(`creditcard.csv`, dézippé à l'étape 5) n'entre jamais dans un dépôt Git,
donc pas davantage dans celui-ci — c'est le rôle de `data/sample.csv`, à la
racine de ce dépôt d'exercices, de le remplacer pour les blocs suivants.

Pas de `requirements.txt` ni de `src/train/train.py` à ce stade : ils
arrivent avec le bloc 2.

### 1. What this block sets up

The very first state of the thread project, before a single line of business
code: the `fraud-detection` repository's skeleton, as block 1 leaves it on
the learner's disk.

- `src/`, `src/data/`, `src/train/`, `src/serve/` — the project's Python
  packages, empty for now (each with its own `__init__.py`).
- `tests/` — empty too, with its own `__init__.py`.
- `notebooks/` — empty, present via `.gitkeep`.
- `docs/cadrage.md` — the mission's deliverable (goal, metrics,
  constraints). The file here is an **example**, not a model answer: the
  file's first line says so.
- `.gitignore` — the learner's project's own (`fraud-detection`), distinct
  from this exercises repository's `.gitignore`. It already excludes
  `.venv/`, the models, and the dataset.

Of the block's six steps, two leave no file behind and so have no trace
here: choosing your machine (`uname -a`, or the WSL install) and installing
Python 3.11 / Git. A third — `git init` and the first commit — leaves no
file either: it's a Git history that belongs to `fraud-detection`, not a
file to copy into this folder. The dataset (`creditcard.csv`, unzipped at
step 5) never enters a Git repository, so it isn't in this one either —
that's the job of `data/sample.csv`, at the root of this exercises
repository, to stand in for it in the blocks that follow.

No `requirements.txt` or `src/train/train.py` at this stage: they arrive
with block 2.

## 2. Comment le vérifier

```bash
cd ~/Mlops_Exercices_Dotika
./setup.sh bloc-1
find bloc-1 -name "*.py" -exec python3 -m py_compile {} +
```

`setup.sh` saute silencieusement l'installation des dépendances et
l'entraînement du modèle (aucun `requirements.txt`, aucun `src/train/
train.py`) : seul le venv se crée. La compilation ne doit renvoyer aucune
erreur.

### 2. How to check it

```bash
cd ~/Mlops_Exercices_Dotika
./setup.sh bloc-1
find bloc-1 -name "*.py" -exec python3 -m py_compile {} +
```

`setup.sh` silently skips installing dependencies and training the model (no
`requirements.txt`, no `src/train/train.py`): only the venv gets created.
Compiling should return no error.

## 3. Ce qu'on doit voir

Vous devriez voir : deux commits. Repo propre, dataset vérifié, cadrage
écrit — le bloc 1 est rejoué en entier.

### 3. What you should see

You should see: two commits. Clean repo, dataset verified, scoping doc
written — block 1 played back in full.

## 4. Le README du projet

Votre projet a lui aussi un `README.md` — écrasé ici par ce mode d'emploi,
qui a besoin de la place : c'est lui que GitHub affiche à l'ouverture du
dossier. À ce stade du cours, celui de `fraud-detection` contient exactement
ceci (étape 3 du bloc, `printf '# fraud-detection\n' > README.md`) :

```
# fraud-detection
```

### 4. The project's README

Your project also has its own `README.md` — overwritten here by this
walkthrough, which needs the room: it's the one GitHub displays when the
folder is opened. At this point in the course, `fraud-detection`'s still
contains exactly this (block step 3, `printf '# fraud-detection\n' >
README.md`):

```
# fraud-detection
```
