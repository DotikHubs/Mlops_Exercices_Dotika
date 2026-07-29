# Bloc 3 — l'API

## 1. Ce que ce bloc ajoute

Votre modèle du bloc 2, servi en temps réel — quatre guichets, un videur,
des tests, une doc qui ne ment pas.

- `src/serve/app.py` — l'application FastAPI : chargement du modèle et du
  scaler une seule fois, au démarrage (`lifespan`), pas à chaque requête ;
  un schéma Pydantic `Transaction` qui joue le videur (`amount: float =
  Field(ge=0)` — toute requête invalide est refusée en 422, champ fautif
  désigné, avant de toucher le modèle) ; et `to_row()`, qui reproduit à
  l'identique l'ordre des colonnes et les deux features dérivées du bloc 2
  (`amount_log`, `hour`) — la parade contre le skew entraînement/serving.
- `tests/test_api.py` — cinq tests avec `TestClient` : le pouls, le cas
  nominal, le 422, le batch, et un cinquième qui rejoue une transaction à la
  fois par l'API et par le pipeline d'entraînement pour vérifier qu'ils
  rendent le même score — la parade contre le skew, mesurée, pas supposée.
- `requirements.txt` — les quatre briques de l'étape 1 ajoutées à celles du
  bloc 2 : `fastapi`, `uvicorn[standard]`, `pydantic`, `pytest`, `httpx`.

Pas de changement au `.gitignore` ni au `README.md` du projet
`fraud-detection` à ce stade (voir § 4).

### 1. What this block adds

Your model from block 2, served in real time — four endpoints, a bouncer,
tests, docs that don't lie.

- `src/serve/app.py` — the FastAPI application: model and scaler loaded
  once, at startup (`lifespan`), not on every request; a Pydantic
  `Transaction` schema that plays the bouncer (`amount: float =
  Field(ge=0)` — any invalid request is turned away with a 422, faulty
  field named, before it ever touches the model); and `to_row()`, which
  reproduces exactly the column order and the two derived features from
  block 2 (`amount_log`, `hour`) — the countermeasure against
  training-serving skew.
- `tests/test_api.py` — five tests with `TestClient`: the pulse, the happy
  path, the 422, the batch, and a fifth that replays a single transaction
  through both the API and the training pipeline to check they produce the
  same score — the countermeasure against skew, measured, not assumed.
- `requirements.txt` — the four building blocks from step 1 added to
  block 2's: `fastapi`, `uvicorn[standard]`, `pydantic`, `pytest`, `httpx`.

No change to the `.gitignore` or to the `fraud-detection` project's
`README.md` at this stage (see § 4).

## 2. Comment le lancer

```bash
cd ~/Mlops_Exercices_Dotika
./setup.sh bloc-3
cd bloc-3 && source .venv/bin/activate
uvicorn src.serve.app:app --port 8000
```

`setup.sh` crée le venv, installe `requirements.txt`, dépose l'échantillon
sous le nom `data/creditcard.csv` et entraîne déjà le modèle une première
fois (`models/model.pkl`, `models/scaler.pkl`) — l'API en a besoin au
démarrage.

### 2. How to run it

```bash
cd ~/Mlops_Exercices_Dotika
./setup.sh bloc-3
cd bloc-3 && source .venv/bin/activate
uvicorn src.serve.app:app --port 8000
```

`setup.sh` creates the venv, installs `requirements.txt`, drops the sample
under the name `data/creditcard.csv`, and already trains the model once
(`models/model.pkl`, `models/scaler.pkl`) — the API needs it at startup.

## 3. Ce qu'on doit voir

Le site l'annonce ainsi : l'API tourne, les quatre guichets répondent, le
422 désigne le champ fautif, pytest est vert, `/docs` décrit tout.

Les quatre guichets, un par un — appel exact et réponse obtenue le
2026-07-28, sur ce dépôt (échantillon, modèle du bloc 2 ci-dessus) :

- `GET /health` — le pouls du service.

  ```bash
  curl -s http://127.0.0.1:8000/health
  ```
  ```
  {"status":"ok","model_loaded":true}
  ```

- `POST /predict` — un verdict pour une transaction.

  ```bash
  curl -s -X POST http://127.0.0.1:8000/predict \
    -H "Content-Type: application/json" \
    -d '{"time": 3600, "amount": 129.90, "v14": -8.31, "v12": -5.20}'
  ```
  ```
  {"fraud_score":0.0183,"verdict":"OK"}
  ```

- `POST /batch` — un verdict par transaction, en un seul appel.

  ```bash
  curl -s -X POST http://127.0.0.1:8000/batch \
    -H "Content-Type: application/json" \
    -d '[{"time": 3600, "amount": 129.90, "v14": -8.31},
         {"time": 7200, "amount": 12.50}]'
  ```
  ```
  {"results":[{"fraud_score":0.832,"verdict":"OK"},{"fraud_score":0.0,"verdict":"OK"}]}
  ```

- `POST /feedback` — le seul guichet qui écrit au lieu de répondre :
  enregistre le verdict humain sur une transaction, dans
  `data/feedback.jsonl` (jamais versionné : voir le `.gitignore`, hérité du
  bloc 1, qui exclut `/data/` en entier).

  ```bash
  curl -s -X POST http://127.0.0.1:8000/feedback \
    -H "Content-Type: application/json" \
    -d '{"transaction_id": "tx-000042", "fraud_confirmed": true}'
  ```
  ```
  {"stored":true}
  ```

Le videur en action — une transaction cassée reçoit un 422, champ fautif
nommé, sans jamais toucher le modèle :

```bash
curl -s -X POST http://127.0.0.1:8000/predict \
  -H "Content-Type: application/json" -w "\nHTTP %{http_code}\n" \
  -d '{"time": 3600, "amount": -50.00}'
```
```
{"detail":[{"type":"greater_than_equal","loc":["body","amount"],"msg":"Input should be greater than or equal to 0","input":-50.0,"ctx":{"ge":0.0}}]}
HTTP 422
```

`GET /openapi.json` ne liste que ces quatre chemins — `/predict`, `/batch`,
`/feedback`, `/health` — pas de cinquième guichet à ce stade : `/metrics`
n'arrive qu'au bloc 7.

```bash
python -m pytest -q
```
```
5 passed in 0.73s
```

### 3. What you should see

The site announces it this way: the API is running, all four endpoints
respond, the 422 names the faulty field, pytest is green, `/docs` describes
everything.

The four endpoints, one by one — exact call and response obtained on
2026-07-28, on this repository (sample, block 2's model above):

- `GET /health` — the service's pulse.

  ```bash
  curl -s http://127.0.0.1:8000/health
  ```
  ```
  {"status":"ok","model_loaded":true}
  ```

- `POST /predict` — a verdict for one transaction.

  ```bash
  curl -s -X POST http://127.0.0.1:8000/predict \
    -H "Content-Type: application/json" \
    -d '{"time": 3600, "amount": 129.90, "v14": -8.31, "v12": -5.20}'
  ```
  ```
  {"fraud_score":0.0183,"verdict":"OK"}
  ```

- `POST /batch` — one verdict per transaction, in a single call.

  ```bash
  curl -s -X POST http://127.0.0.1:8000/batch \
    -H "Content-Type: application/json" \
    -d '[{"time": 3600, "amount": 129.90, "v14": -8.31},
         {"time": 7200, "amount": 12.50}]'
  ```
  ```
  {"results":[{"fraud_score":0.832,"verdict":"OK"},{"fraud_score":0.0,"verdict":"OK"}]}
  ```

- `POST /feedback` — the only endpoint that writes instead of answering:
  records the human verdict on a transaction, into `data/feedback.jsonl`
  (never versioned: see the `.gitignore`, inherited from block 1, which
  excludes all of `/data/`).

  ```bash
  curl -s -X POST http://127.0.0.1:8000/feedback \
    -H "Content-Type: application/json" \
    -d '{"transaction_id": "tx-000042", "fraud_confirmed": true}'
  ```
  ```
  {"stored":true}
  ```

The bouncer in action — a broken transaction gets a 422, faulty field named,
without ever touching the model:

```bash
curl -s -X POST http://127.0.0.1:8000/predict \
  -H "Content-Type: application/json" -w "\nHTTP %{http_code}\n" \
  -d '{"time": 3600, "amount": -50.00}'
```
```
{"detail":[{"type":"greater_than_equal","loc":["body","amount"],"msg":"Input should be greater than or equal to 0","input":-50.0,"ctx":{"ge":0.0}}]}
HTTP 422
```

`GET /openapi.json` lists only these four paths — `/predict`, `/batch`,
`/feedback`, `/health` — no fifth endpoint at this stage: `/metrics` only
arrives in block 7.

```bash
python -m pytest -q
```
```
5 passed in 0.73s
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

Your project also has its own `README.md` — overwritten here by this
walkthrough, which needs the room: it's the one GitHub displays when the
folder is opened. At this point in the course, `fraud-detection`'s still
contains exactly this (unchanged since block 1):

```
# fraud-detection
```
