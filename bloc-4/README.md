# Bloc 4 — le conteneur

## 1. Ce que ce bloc ajoute

Votre API du bloc 3, mise en boîte — le même environnement d'exécution
sur n'importe quelle machine, plus la machine de celui qui l'a lancée.

- `Dockerfile` — la recette exécutable, en multi-stage : un stage
  `builder` qui installe les dépendances dans `/install`
  (`pip install --prefix=/install`), et un stage final qui ne récupère
  que ce résultat (`COPY --from=builder /install /usr/local`) avant d'y
  copier `src/` et `models/`. Un utilisateur non-root (`adduser` +
  `USER apiuser`) borne l'écriture du conteneur à `/app/data` — rien
  d'autre, ni le code ni les librairies.
- `.dockerignore` — ce qui ne part jamais dans le contexte d'un
  `docker build` : `data/`, `.venv/`, `.git/`, `.env`, les notebooks, le
  Python précompilé (`**/__pycache__/`, `**/*.pyc` — le double-astérisque
  compte, les motifs du `.dockerignore` ne sont pas récursifs).
- `docker-compose.yml` — les trois services du système : `api` (construite
  depuis ce Dockerfile), `db` (PostgreSQL 16, healthcheck `pg_isready`) et
  `mlflow` (serveur de tracking, backend SQLite). `api` attend que `db`
  soit *healthy* et que `mlflow` ait démarré avant de se lancer.
- `requirements.txt` — resserré aux sept dépendances que l'image sert
  réellement en production (`fastapi`, `uvicorn[standard]`, `pydantic`,
  `scikit-learn`, `joblib`, `numpy`, `pandas`) : `jupyter`, `matplotlib`,
  `pytest` et `httpx` du bloc 3 en sortent — outils de développement,
  sans usage dans le conteneur qui sert `/predict`.

`src/serve/app.py` ne change pas à ce bloc : l'image scelle le code du
bloc 3 tel quel — la question de savoir quel modèle tourne réellement en
production, elle, ouvre le bloc 5.

Pas de changement au `.gitignore` ni au `README.md` du projet
`fraud-detection` à ce stade (voir § 4).

### 1. What this block adds

Your block 3 API, boxed up — the same execution environment on any
machine, no longer that of whoever launched it.

- `Dockerfile` — the executable recipe, multi-stage: a `builder` stage
  that installs the dependencies into `/install`
  (`pip install --prefix=/install`), and a final stage that picks up
  only that result (`COPY --from=builder /install /usr/local`) before
  copying `src/` and `models/` into it. A non-root user (`adduser` +
  `USER apiuser`) restricts the container's write access to
  `/app/data` — nothing else, neither the code nor the libraries.
- `.dockerignore` — what never travels into a `docker build`'s
  context: `data/`, `.venv/`, `.git/`, `.env`, the notebooks,
  precompiled Python (`**/__pycache__/`, `**/*.pyc` — the double
  asterisk matters, `.dockerignore` patterns are not recursive).
- `docker-compose.yml` — the system's three services: `api` (built
  from this Dockerfile), `db` (PostgreSQL 16, `pg_isready`
  healthcheck) and `mlflow` (tracking server, SQLite backend). `api`
  waits for `db` to be *healthy* and for `mlflow` to have started
  before launching.
- `requirements.txt` — narrowed down to the seven dependencies the
  image actually serves in production (`fastapi`, `uvicorn[standard]`,
  `pydantic`, `scikit-learn`, `joblib`, `numpy`, `pandas`): `jupyter`,
  `matplotlib`, `pytest` and `httpx` from block 3 drop out —
  development tools, with no use inside the container that serves
  `/predict`.

`src/serve/app.py` does not change in this block: the image seals
block 3's code as is — the question of which model actually runs in
production is the one that opens block 5.

No change to the `.gitignore` or to the `fraud-detection` project's
`README.md` at this stage (see §4).

## 2. Comment le lancer

Le Dockerfile embarque le modèle par `COPY models/ models/` : il doit
donc exister sur votre machine **avant** `docker build`, sans quoi le
build réussit mais l'image démarre sans modèle.

```bash
cd ~/Mlops_Exercices_Dotika
./setup.sh bloc-4
cd bloc-4
docker build -t fraud-api:0.2 .
docker run -d -p 8000:8000 --name fraud-api fraud-api:0.2
curl -s http://127.0.0.1:8000/health
docker stop fraud-api && docker rm fraud-api
```

`setup.sh` crée le venv, installe `requirements.txt`, dépose l'échantillon
sous le nom `data/creditcard.csv` et entraîne le modèle
(`models/model.pkl`, `models/scaler.pkl`) — c'est ce dernier point que le
Dockerfile consomme, pas le venv lui-même.

Pour lever le système complet (API + base + MLflow) :

```bash
docker compose up -d
docker compose ps -a
curl -s http://127.0.0.1:8000/health
curl -s -o /dev/null -w "MLflow: HTTP %{http_code}\n" http://127.0.0.1:5000
docker compose exec db pg_isready -U dotika
docker compose down
```

### 2. How to run it

The Dockerfile bundles the model via `COPY models/ models/`: it must
therefore exist on your machine **before** `docker build`, otherwise
the build succeeds but the image starts without a model.

```bash
cd ~/Mlops_Exercices_Dotika
./setup.sh bloc-4
cd bloc-4
docker build -t fraud-api:0.2 .
docker run -d -p 8000:8000 --name fraud-api fraud-api:0.2
curl -s http://127.0.0.1:8000/health
docker stop fraud-api && docker rm fraud-api
```

`setup.sh` creates the venv, installs `requirements.txt`, drops the
sample under the name `data/creditcard.csv`, and trains the model
(`models/model.pkl`, `models/scaler.pkl`) — it's this last point the
Dockerfile consumes, not the venv itself.

To bring up the full system (API + database + MLflow):

```bash
docker compose up -d
docker compose ps -a
curl -s http://127.0.0.1:8000/health
curl -s -o /dev/null -w "MLflow: HTTP %{http_code}\n" http://127.0.0.1:5000
docker compose exec db pg_isready -U dotika
docker compose down
```

## 3. Ce qu'on doit voir

Le site l'annonce ainsi : le build passe sans erreur, l'image est listée
avec sa taille, `/health` répond depuis la boîte, et `docker compose up`
lève les trois portes (API, PostgreSQL, MLflow).

Build et taille — mesurés le 2026-07-28, sur ce dépôt (macOS arm64,
Docker 29.6.1, versions épinglées de ce README) :

```bash
docker build -t fraud-api:0.2 .
docker images fraud-api --format 'table {{.Repository}}:{{.Tag}}\t{{.Size}}'
```
```
REPOSITORY:TAG    SIZE
fraud-api:0.2     758MB
```

`/health` depuis le conteneur — même réponse qu'en local au bloc 3,
`src/serve/app.py` n'ayant pas changé :

```bash
curl -s http://127.0.0.1:8000/health
```
```
{"status":"ok","model_loaded":true}
```

`/predict` depuis le conteneur, transaction identique à celle du bloc 3 —
même score : la boîte ne dérive pas le résultat.

```bash
curl -s -X POST http://127.0.0.1:8000/predict \
  -H "Content-Type: application/json" \
  -d '{"time": 3600, "amount": 129.90, "v14": -8.31, "v12": -5.20}'
```
```
{"fraud_score":0.0183,"verdict":"OK"}
```

`whoami` dans le conteneur en marche confirme le non-root, et la version
de scikit-learn confirme que `requirements.txt` a bien été lu :

```bash
docker exec fraud-api sh -c 'whoami && ls models/ && python -c "import sklearn; print(sklearn.__version__)"'
```
```
apiuser
model.pkl
scaler.pkl
1.5.2
```

`docker compose up` — les trois services, vérifiés le 2026-07-28 :

```
NAME              IMAGE                           SERVICE   STATUS
bloc-4-api-1      fraud-api:0.2                   api       Up
bloc-4-db-1       postgres:16-alpine              db        Up (healthy)
bloc-4-mlflow-1   ghcr.io/mlflow/mlflow:v2.22.0    mlflow    Up
```
```bash
curl -s http://127.0.0.1:8000/health
# {"status":"ok","model_loaded":true}
curl -s -o /dev/null -w "MLflow: HTTP %{http_code}\n" http://127.0.0.1:5000
# MLflow: HTTP 200
docker compose exec db pg_isready -U dotika
# /var/run/postgresql:5432 - accepting connections
```

Piège rencontré en vérifiant ce dossier, à connaître si `docker compose up`
répond sans jamais reconstruire l'image : Compose ne rebâtit `api` que si
l'image `fraud-api:0.2` n'existe pas déjà sur la machine. Si un autre
travail a laissé une image portant ce même nom, `docker compose up` la
réutilise telle quelle, en silence — `docker compose up -d --build` force
la reconstruction depuis ce dossier.

Second piège, sur Mac : le service `mlflow` publie le port 5000, et **le
récepteur AirPlay de macOS écoute déjà dessus**. `docker compose up` s'arrête
alors sur `bind: address already in use`, sans que la configuration soit en
cause. `lsof -nP -iTCP:5000 -sTCP:LISTEN` montre `ControlCenter`, et
`curl -sI localhost:5000` répond `Server: AirTunes/...`. Deux sorties : couper
le récepteur (Réglages → Général → AirDrop et Handoff), ou publier MLflow sur
un autre port de la machine — `"5001:5000"`, seule la partie gauche change.
Rencontré le 2026-08-03, macOS, Docker 29.6.1.

`requirements.txt` a été réécrit à ce bloc (§1) : sept paquets de
production, plus `jupyter`, `matplotlib` et les outils de test
(`pytest`, `httpx`) du bloc 3 qui en sortent. Dans le cours, l'apprenant
garde un seul venv qui grossit bloc après bloc — `pip install -r` n'y
retire jamais rien, ces quatre paquets restent donc disponibles chez lui.
Ici, `./setup.sh bloc-4` crée un venv **neuf** et n'installe que ce
`requirements.txt` : dans ce dossier précis, `tests/test_api.py` hérité
du bloc 3 et `src/train/evaluate.py` hérité du bloc 2 ne tournent plus
tels quels — pas parce qu'ils sont cassés, mais parce que leurs
dépendances ne sont plus dans ce venv. Une image de production, elle
non plus, n'embarque pas ses outils de test.

Pour les rejouer dans ce dossier :

```bash
source .venv/bin/activate
pip install pytest httpx matplotlib==3.9.2 jupyter
python -m pytest -q
python -m src.train.evaluate
```

Vérifié le 2026-07-28, sur ce dépôt :

```
5 passed in 2.04s
```
```
TN=3993  FP=0  FN=2  TP=5
saved: reports/pr_curve.png
          Time  Amount     score
16638  28726.0   99.99  0.000003
10255  76857.0    1.00  0.052168
```

### 3. What you should see

The site puts it this way: the build passes without error, the image
is listed with its size, `/health` answers from the box, and
`docker compose up` raises all three doors (API, PostgreSQL, MLflow).

Build and size — measured on 2026-07-28, on this repository (macOS
arm64, Docker 29.6.1, this README's pinned versions):

```bash
docker build -t fraud-api:0.2 .
docker images fraud-api --format 'table {{.Repository}}:{{.Tag}}\t{{.Size}}'
```
```
REPOSITORY:TAG    SIZE
fraud-api:0.2     758MB
```

`/health` from the container — same response as locally in block 3,
since `src/serve/app.py` hasn't changed:

```bash
curl -s http://127.0.0.1:8000/health
```
```
{"status":"ok","model_loaded":true}
```

`/predict` from the container, the same transaction as block 3's —
same score: the box does not drift the result.

```bash
curl -s -X POST http://127.0.0.1:8000/predict \
  -H "Content-Type: application/json" \
  -d '{"time": 3600, "amount": 129.90, "v14": -8.31, "v12": -5.20}'
```
```
{"fraud_score":0.0183,"verdict":"OK"}
```

`whoami` inside the running container confirms the non-root user, and
the scikit-learn version confirms `requirements.txt` was indeed read:

```bash
docker exec fraud-api sh -c 'whoami && ls models/ && python -c "import sklearn; print(sklearn.__version__)"'
```
```
apiuser
model.pkl
scaler.pkl
1.5.2
```

`docker compose up` — the three services, verified on 2026-07-28:

```
NAME              IMAGE                           SERVICE   STATUS
bloc-4-api-1      fraud-api:0.2                   api       Up
bloc-4-db-1       postgres:16-alpine              db        Up (healthy)
bloc-4-mlflow-1   ghcr.io/mlflow/mlflow:v2.22.0    mlflow    Up
```
```bash
curl -s http://127.0.0.1:8000/health
# {"status":"ok","model_loaded":true}
curl -s -o /dev/null -w "MLflow: HTTP %{http_code}\n" http://127.0.0.1:5000
# MLflow: HTTP 200
docker compose exec db pg_isready -U dotika
# /var/run/postgresql:5432 - accepting connections
```

A pitfall hit while verifying this folder, worth knowing if
`docker compose up` answers without ever rebuilding the image: Compose
only rebuilds `api` if the `fraud-api:0.2` image does not already
exist on the machine. If some other piece of work left an image under
that same name, `docker compose up` silently reuses it as is —
`docker compose up -d --build` forces a rebuild from this folder.

A second pitfall, on Mac: the `mlflow` service publishes port 5000, and
**macOS's AirPlay receiver already listens there**. `docker compose up` then
stops on `bind: address already in use`, with nothing wrong in the
configuration. `lsof -nP -iTCP:5000 -sTCP:LISTEN` shows `ControlCenter`, and
`curl -sI localhost:5000` answers `Server: AirTunes/...`. Two ways out: turn
the receiver off (Settings → General → AirDrop & Handoff), or publish MLflow on
another port of the machine — `"5001:5000"`, only the left-hand side changes.
Hit on 2026-08-03, macOS, Docker 29.6.1.

`requirements.txt` was rewritten in this block (§1): seven production
packages, plus `jupyter`, `matplotlib` and the test tools (`pytest`,
`httpx`) from block 3, which drop out of it. In the course, the
learner keeps a single venv that grows block after block —
`pip install -r` never removes anything from it, so these four
packages stay available on their machine. Here, `./setup.sh bloc-4`
creates a **fresh** venv and installs only this `requirements.txt`: in
this specific folder, `tests/test_api.py` inherited from block 3 and
`src/train/evaluate.py` inherited from block 2 no longer run as they
are — not because they are broken, but because their dependencies are
no longer in this venv. A production image, too, does not ship its
test tools.

To replay them in this folder:

```bash
source .venv/bin/activate
pip install pytest httpx matplotlib==3.9.2 jupyter
python -m pytest -q
python -m src.train.evaluate
```

Verified on 2026-07-28, on this repository:

```
5 passed in 2.04s
```
```
TN=3993  FP=0  FN=2  TP=5
saved: reports/pr_curve.png
          Time  Amount     score
16638  28726.0   99.99  0.000003
10255  76857.0    1.00  0.052168
```

## 4. Le README du projet

Votre projet a lui aussi un `README.md` — écrasé ici par ce mode d'emploi,
qui a besoin de la place : c'est lui que GitHub affiche à l'ouverture du
dossier. À ce stade du cours, celui de `fraud-detection` contient encore
exactement ceci (inchangé depuis le bloc 1) :

```
# fraud-detection
```

### 4. The project's README

Your project has a `README.md` too — overwritten here by this how-to
guide, which needs the room: it's the one GitHub displays when the
folder is opened. At this point in the course, `fraud-detection`'s
still contains exactly this (unchanged since block 1):

```
# fraud-detection
```
