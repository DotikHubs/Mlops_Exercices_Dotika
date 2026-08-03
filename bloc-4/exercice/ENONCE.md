# Bloc 4 — la mission : mettre le détecteur en boîte

**Cinquante minutes pour la mission. Aucune étape imposée.** Les quatre TP
ci-dessous la préparent pendant le cours ; la mission les rassemble.

## Le contexte

Ton détecteur de fraude tourne. Sur **ta** machine.

Lundi matin, un collègue clone le dépôt. Il n'a pas Python. Il ne lira aucune
documentation. Le système doit être **debout**.

## Le point de départ

Tu ne pars pas d'une page blanche. `./preparer.sh` apporte ici le détecteur tel
qu'il sort du bloc 3 — on ne t'a rien retiré.

```bash
./setup.sh bloc-3        # depuis la racine du dépôt : venv, données, modèle
cd bloc-4/exercice
./preparer.sh
```

| Déjà là | Absent |
|---|---|
| `src/serve/app.py` — l'API, quatre guichets, port 8000 | rien ne décrit une **image** |
| `models/` — le modèle entraîné et son scaler | rien ne décrit le **système** |
| `tests/` — les tests du bloc précédent | rien ne dit ce qui **ne doit pas** partir dans le contexte |

**Tu n'écris pas de Python aujourd'hui. Tu écris ce qui l'emballe.**

## Le livrable — quatre fichiers, pas un de plus

| | Fichier | Ce qu'il décrit |
|---|---|---|
| 01 | `Dockerfile` | la recette de l'image : ce qui doit exister dedans, et dans quel ordre |
| 02 | `.dockerignore` | ce qui ne monte jamais dans le contexte de construction |
| 03 | `docker-compose.yml` | les services, leurs liens, ce qui survit |
| 04 | `requirements.txt` | les dépendances, toutes versions figées |

Les quatre sont dans ce dossier, troués de tout ce qui t'appartient.

**Ce qui ne doit pas exister** : un script de lancement, une documentation
d'installation. *Si tu as besoin d'expliquer comment lancer, c'est raté.*

## Les quatre TP

Ils se font pendant le cours, chacun après sa partie.

**TP 0 · Prends la main** *(20 min, rien à écrire)* — des conteneurs déjà
faits : `hello-world`, un Python 3.11 sans l'installer, un Ubuntu où tu
installes un paquet. Tu regardes, tu sors.

**TP 1 · Construis et pèse** *(20 min)* — écris le `.dockerignore`, construis
l'image, note sa taille. Change une ligne de code, reconstruis : regarde
quelles couches sortent du cache. Recommence en modifiant `requirements.txt`,
et compare les deux durées. → `./check.sh 1`

**TP 2 · Affûte la boîte** *(20 min)* — passe le `Dockerfile` en construction à
deux étages. Reconstruis, et explique l'écart entre les deux tailles.
→ `./check.sh 2`

**TP 3 · Réponds et souviens-toi** *(25 min)* — publie le port côté machine et
côté conteneur. Branche un volume sur le dossier où le service écrit. Écris des
données, détruis le conteneur, relance : les données sont toujours là.
→ `./check.sh 3`

## Les neuf critères d'acceptation

C'est fini quand ces neuf points passent. Vrai ou faux, **tu vérifies seul** :
`./check.sh`

### Ça marche

1. Depuis un clone propre, **une seule commande** met tout debout.
2. L'appel de **vérification de santé** répond, et il répond **200**.
3. L'appel de **prédiction** renvoie une prédiction.
4. L'API atteint la base de données par son **nom**, pas par une adresse.
5. On détruit tout, on relance : **les données sont toujours là**. → `./check.sh 5`

### C'est propre

6. Le programme, dans le conteneur, **ne tourne pas en administrateur**.
7. Les **journaux** du service se lisent depuis l'extérieur.
8. **Aucun secret** n'apparaît dans l'historique de l'image (`docker history`).
9. L'image pèse **moins de 900 Mo**.

> Le plafond est calé sur `fraud-api:0.2` : **758 Mo** mesurés le 28 juillet
> 2026, macOS arm64. Si tu es largement au-dessus, c'est le TP 2 qu'il faut
> repasser.

## Le piège du port 5000, sur Mac

Sur macOS, **le récepteur AirPlay écoute sur le port 5000** — celui-là même que
réclame MLflow. `docker compose up` s'arrête alors sur :

```
Error response from daemon: ports are not available:
listen tcp 0.0.0.0:5000: bind: address already in use
```

Ta configuration n'y est pour rien. Regarde qui occupe le port :

```bash
lsof -nP -iTCP:5000 -sTCP:LISTEN
curl -sI localhost:5000 | grep -i '^server'
```

`ControlCenter` et `Server: AirTunes/...` désignent AirPlay. Deux sorties : le
couper (Réglages → Général → AirDrop et Handoff → Récepteur AirPlay), ou publier
MLflow ailleurs sur ta machine — `"5001:5000"`, seule la partie gauche change.
La seconde ne coûte rien et vaut mieux : un port occupé sur un poste de travail
est une situation ordinaire, pas un accident.

*Rencontré et vérifié le 2026-08-03, macOS, Docker 29.6.1.*

## Le corrigé

Il est **au-dessus de ce dossier** : `bloc-4/` porte les quatre fichiers dans
leur version finale, et son `README.md` explique chaque choix. À ouvrir après
avoir cherché — une réponse lue avant ne laisse aucune trace.

---

# Block 4 — the mission: box up the detector

**Fifty minutes for the mission. No prescribed steps.** The four labs below
prepare it during the course; the mission brings them together.

## The context

Your fraud detector runs. On **your** machine.

Monday morning, a colleague clones the repository. They have no Python. They
will read no documentation. The system must be **up**.

## The starting point

You are not starting from a blank page. `./preparer.sh` brings the detector
here as it comes out of block 3 — nothing has been taken away from you.

```bash
./setup.sh bloc-3        # from the repo root: venv, data, model
cd bloc-4/exercice
./preparer.sh
```

| Already there | Missing |
|---|---|
| `src/serve/app.py` — the API, four endpoints, port 8000 | nothing describes an **image** |
| `models/` — the trained model and its scaler | nothing describes the **system** |
| `tests/` — the previous block's tests | nothing says what must **never** enter the build context |

**You are not writing Python today. You are writing what wraps it.**

## The deliverable — four files, not one more

| | File | What it describes |
|---|---|---|
| 01 | `Dockerfile` | the image's recipe: what must exist inside, and in what order |
| 02 | `.dockerignore` | what never travels into the build context |
| 03 | `docker-compose.yml` | the services, their links, what survives |
| 04 | `requirements.txt` | the dependencies, every version pinned |

All four are in this folder, with holes where your part belongs.

**What must not exist**: a launch script, an installation guide. *If you need
to explain how to start it, you have failed.*

## The four labs

They happen during the course, each after its own part.

**Lab 0 · Take the wheel** *(20 min, nothing to write)* — ready-made
containers: `hello-world`, a Python 3.11 without installing it, an Ubuntu where
you install a package. You look, you leave.

**Lab 1 · Build it and weigh it** *(20 min)* — write the `.dockerignore`, build
the image, note its size. Change one line of code, rebuild: watch which layers
come out of the cache. Do it again editing `requirements.txt`, and compare the
two durations. → `./check.sh 1`

**Lab 2 · Sharpen the box** *(20 min)* — move the `Dockerfile` to a two-stage
build. Rebuild, and explain the gap between the two sizes. → `./check.sh 2`

**Lab 3 · Answer and remember** *(25 min)* — publish the port, machine side and
container side. Mount a volume on the folder the service writes to. Write data,
destroy the container, restart: the data is still there. → `./check.sh 3`

## The nine acceptance criteria

It is done when these nine pass. True or false, **you check them yourself**:
`./check.sh`

### It works

1. From a clean clone, **a single command** brings everything up.
2. The **health** endpoint answers, and it answers **200**.
3. The **prediction** endpoint returns a prediction.
4. The API reaches the database by its **name**, not by an address.
5. Destroy everything, restart: **the data is still there**. → `./check.sh 5`

### It is clean

6. The program, inside the container, **does not run as administrator**.
7. The service's **logs** can be read from the outside.
8. **No secret** appears in the image's history (`docker history`).
9. The image weighs **under 900 MB**.

> The ceiling is calibrated on `fraud-api:0.2`: **758 MB** measured on 28 July
> 2026, macOS arm64. If you are well above it, lab 2 is the one to redo.

## The port 5000 trap, on Mac

On macOS, **the AirPlay receiver listens on port 5000** — the very one MLflow
asks for. `docker compose up` then stops on:

```
Error response from daemon: ports are not available:
listen tcp 0.0.0.0:5000: bind: address already in use
```

Your configuration is not at fault. Look at who holds the port:

```bash
lsof -nP -iTCP:5000 -sTCP:LISTEN
curl -sI localhost:5000 | grep -i '^server'
```

`ControlCenter` and `Server: AirTunes/...` mean AirPlay. Two ways out: turn it
off (Settings → General → AirDrop & Handoff → AirPlay Receiver), or publish
MLflow somewhere else on your machine — `"5001:5000"`, only the left-hand side
changes. The second costs nothing and is the better habit: a busy port on a
workstation is an ordinary situation, not an accident.

*Hit and verified on 2026-08-03, macOS, Docker 29.6.1.*

## The solution

It sits **one folder up**: `bloc-4/` carries the four files in their final
form, and its `README.md` explains every choice. Open it after searching — an
answer read beforehand leaves nothing behind.
