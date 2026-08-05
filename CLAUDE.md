# CLAUDE.md — Exercices MLOps (Dotika)

> **⚑ À LIRE EN DÉBUT DE SESSION** — voir [`JOURNAL-SESSIONS.md`](./JOURNAL-SESSIONS.md).
> Il porte l'état courant, les décisions permanentes et les chantiers en cours.
> Le lire en premier, et **le tenir à jour** après tout travail notable.

## Le dépôt en deux lignes

Les exercices publics de la formation MLOps Dotika. Un dossier par bloc — chacun
est l'état du projet fil rouge (un détecteur de fraude) **à la fin** de ce
bloc — plus `missions/`, des exercices Docker courts et autonomes.

Public, sur `github.com/DotikHubs/Mlops_Exercices_Dotika`. Tout ce qui est
poussé est visible immédiatement.

## ⚠ Ce dépôt a un jumeau, et c'est lui qui commande

Le cours vit dans **`DotikHubs/Mlops`** (local : `~/Documents/Mlops-Training`).
Ce dépôt-ci n'est **qu'une copie, resynchronisée à la main** : si les deux se
contredisent, **le cours fait foi**.

**Avant tout travail qui touche à la numérotation, aux noms de blocs, ou à la
correspondance cours ↔ exercices : lire `~/Documents/Mlops-Training/CLAUDE.md`
et son `JOURNAL-SESSIONS.md`.** Ils portent des contraintes que ce dépôt subit
sans les documenter.

La plus importante, à ne jamais enfreindre :

> **Deux numérotations depuis le 2026-07-30.** Le bloc 2 est sorti du parcours.
> Le numéro **technique** nomme les fichiers et ne bouge jamais (`bloc-4/` ici,
> `bloc-4.html` là-bas) ; le numéro **affiché** suit le parcours sans trou.
> **`bloc-4/` est donc « Bloc 3 · Docker » à l'écran.** Ne **jamais** renommer
> un dossier pour « aligner » : ça casserait les URLs déployées, les notes des
> apprenants et les liens du cours vers ce dépôt.

Le cours pointe ici par des URL en dur — `missions/docker-03-tetris`, etc. Le
deck Docker en compte quatorze. Renommer ou déplacer un dossier de mission les
casse toutes, en silence.

## Deux natures de contenu, à ne pas confondre

| | `bloc1_2/`, `bloc-3/` … `bloc-8/`, `bloc-bonus/` | `missions/` |
|---|---|---|
| Ce que c'est | l'état **final** du fil rouge à la fin du bloc | des exercices autonomes, sans lien avec la fraude |
| Le code | complet, qui tourne | **à trous** (`TODO` dans les `Dockerfile`) |
| Le rôle | filet de rattrapage, référence à relire | faire travailler, seul, avant la session |
| L'autocorrection | la section 3 du README (« ce qu'on doit voir »), à l'œil | `./check.sh [N]`, automatique |
| Le corrigé | le dossier lui-même **est** le corrigé | `missions/solutions/`, séparé |

Conséquence pratique : **un bloc ne contient pas d'exercice**. Quelqu'un qui
cherche « le lab 3 » dans `bloc-4/` ne le trouvera pas — le pas-à-pas est dans
le deck du cours, ce dépôt donne l'arrivée et de quoi la vérifier.

## Conventions d'écriture

- **Bilingue, toujours** : la version française d'abord, puis l'anglaise, sous
  un titre de même niveau (`## 3.` puis `### 3.`) ou après un `---` dans les
  missions. Jamais l'une sans l'autre.
- **Les chiffres se mesurent, ils ne s'estiment pas.** Toute taille, durée ou
  sortie affichée dans un README a été obtenue en l'exécutant, et porte sa date
  et sa plateforme (« mesuré le 2026-07-28, macOS arm64, Docker 29.6.1 »).
- **Pas d'emoji** hors des `✅`/`❌` des `check.sh`.
- Le tutoiement dans les missions, le vouvoiement dans les blocs — l'usage
  existant de chaque fichier prime.

## Les missions

Cinq missions Docker, indépendantes du fil rouge, prescrites par le cours à des
moments précis (voir `missions/README.md`). Chacune contient un énoncé, un
`Dockerfile` à trous quand il y a lieu, et un `check.sh`.

**Les corrigés sont dans `missions/solutions/`**, un dossier par mission, avec
un `CORRIGE.md` qui explique *pourquoi* la solution prend cette forme. Ils ne
reprennent **pas** les fichiers fournis (`app.py`, `start.sh`, `db/init.sql`) :
ces `Dockerfile` se construisent depuis le dossier de leur mission.

### Écrire ou modifier un `check.sh`

Il constate l'état réel de Docker — images, conteneurs, drapeaux, montages — il
ne lit pas ce que l'apprenant a écrit. Trois règles apprises à ses dépens :

1. **Interroger le serveur, pas le client.** `docker --version` répond moteur
   éteint ; seul `docker version --format '{{.Server.Version}}'` prouve que
   Docker travaille. Les missions 01 à 04 ont un garde-fou `moteur_pret` en
   tête, qui sort en **code 2** (poste pas prêt, ni réussite ni échec).
2. **Un message d'échec dit où chercher**, pas seulement que c'est raté :
   « vitetris est installé mais hors du PATH : c'est le deuxième TODO ».
3. **`all` n'enchaîne pas les étapes contradictoires.** Une étape qui exige un
   conteneur vivant et une autre qui exige sa suppression ne peuvent pas passer
   ensemble. Les `case … all)` sautent délibérément certaines étapes, et un
   commentaire le dit dans chaque fichier — **ne pas « corriger »**.

## Pièges du dépôt

- **`bloc-*/data/` est exclu en entier** par le `.gitignore` racine, et c'est
  délibéré : les blocs 6 à 8 portent un `!data/sample.csv` fidèle au cours, qui
  gagnerait ici et ferait entrer 10,6 Mo par dossier. Le commentaire du
  `.gitignore` l'explique — ne pas le simplifier.
- **`setup.sh <bloc>` n'écrase jamais un fichier présent** : il dépose
  `data/sample.csv` sous le nom `data/creditcard.csv` que le code attend en
  dur. Le code du cours n'est pas modifié pour lui.
- **`missions/docker-04-doom/wads/` n'est pas versionné**, et c'est l'exercice :
  l'étape 3 fabrique les WAD avec un conteneur jetable.
- **Les `.DS_Store` ne sont pas ignorés** — attention au `git add -A`.

## Commandes

```bash
./setup.sh bloc-4                      # venv, dépendances, données, modèle
cd missions/docker-03-tetris && ./check.sh      # une mission, toutes ses étapes
cd missions/docker-03-tetris && ./check.sh 2    # une seule étape
bash -n missions/*/check.sh            # syntaxe des vérificateurs
```
