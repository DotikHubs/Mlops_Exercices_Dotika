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

## 3. Ce qu'on doit voir

Vous devriez voir : deux commits. Repo propre, dataset vérifié, cadrage
écrit — le bloc 1 est rejoué en entier.

## 4. Le README du projet

Votre projet a lui aussi un `README.md` — écrasé ici par ce mode d'emploi,
qui a besoin de la place : c'est lui que GitHub affiche à l'ouverture du
dossier. À ce stade du cours, celui de `fraud-detection` contient exactement
ceci (étape 3 du bloc, `printf '# fraud-detection\n' > README.md`) :

```
# fraud-detection
```
