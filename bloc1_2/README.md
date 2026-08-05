# Blocs 1 et 2 — le modèle et son API

## 1. Ce que ce bloc ajoute

Le fil rouge de bout en bout, dans sa version la plus courte : entraîner un
détecteur de fraude, puis le servir derrière une API HTTP. Deux fichiers, cent
quatre-vingts lignes en tout.

| Fichier | Rôle |
|---|---|
| `train.py` | lit `data/creditcard.csv`, entraîne, écrit `model.pkl` |
| `api.py` | charge `model.pkl` au démarrage, l'expose sur trois routes |
| `commandes.md` | le mémo copier-coller pour interroger l'API |
| `exemple_fraude.json`, `exemple_normale.json` | deux vraies transactions du dataset |

Ce bloc répond à deux questions qui coûtent cher quand on les découvre en
séance.

**Dans quel ordre passer les colonnes au modèle ?** `train.py` entraîne sur un
`DataFrame`, pas sur un tableau numpy. scikit-learn mémorise alors le nom et
l'ordre des colonnes dans `model.feature_names_in_`, et cette liste part dans
le `.pkl`. L'API s'en sert pour reconstruire l'entrée au lieu de la réécrire à
la main :

```python
X = pd.DataFrame([transaction.model_dump()])[model.feature_names_in_]
```

Le `.pkl` cesse d'être une boîte noire : `GET /features` affiche ce qu'il
attend. Aucune liste de colonnes n'est recopiée nulle part.

**Quand charger le modèle ?** Une seule fois, au démarrage de l'API, dans le
`lifespan` de FastAPI. Le charger dans `/predict` relirait le fichier à chaque
requête.

Les trente champs sont déclarés un par un dans le modèle Pydantic. C'est
verbeux, et c'est le but : `/docs` affiche le formulaire complet, préremplit
une vraie fraude, et un champ manquant ou mal typé ressort en 422 en nommant
le coupable.

### 1. What this block adds

The thread project end to end, in its shortest form: train a fraud detector,
then serve it behind an HTTP API. Two files, one hundred and eighty lines in
total.

| File | Role |
|---|---|
| `train.py` | reads `data/creditcard.csv`, trains, writes `model.pkl` |
| `api.py` | loads `model.pkl` at startup, exposes it on three routes |
| `commandes.md` | the copy-paste memo for querying the API |
| `exemple_fraude.json`, `exemple_normale.json` | two real transactions from the dataset |

This block answers two questions that are expensive to discover during a
session.

**In which order should the columns be passed to the model?** `train.py`
trains on a `DataFrame`, not on a numpy array. scikit-learn then records the
name and order of the columns in `model.feature_names_in_`, and that list
travels inside the `.pkl`. The API uses it to rebuild the input instead of
rewriting it by hand:

```python
X = pd.DataFrame([transaction.model_dump()])[model.feature_names_in_]
```

The `.pkl` stops being a black box: `GET /features` shows what it expects. No
column list is copied anywhere.

**When should the model be loaded?** Once, at API startup, in FastAPI's
`lifespan`. Loading it inside `/predict` would re-read the file on every
request.

The thirty fields are declared one by one in the Pydantic model. That is
verbose, and deliberately so: `/docs` shows the full form, pre-fills a real
fraud case, and a missing or ill-typed field comes back as a 422 naming the
culprit.

## 2. Comment le lancer

```bash
./setup.sh bloc1_2                 # venv, dépendances, données
source bloc1_2/.venv/bin/activate
cd bloc1_2
python train.py                    # produit model.pkl
python api.py                      # puis http://127.0.0.1:8000/docs
```

`setup.sh` dépose l'échantillon de 20 000 transactions sous le nom
`data/creditcard.csv` que le code attend en dur, et n'écrase jamais un fichier
déjà présent. Pour travailler sur le dataset complet, déposez-le vous-même à
cette place avant d'entraîner.

`model.pkl` n'est pas versionné : il se régénère par `python train.py`. C'est
voulu — un `.pkl` construit avec une autre version de scikit-learn que la
vôtre ne se recharge pas de façon fiable. `requirements.txt` épingle les
versions pour que tout le monde produise le même.

Les commandes `curl` pour interroger l'API sont dans `commandes.md`.

### 2. How to run it

```bash
./setup.sh bloc1_2                 # venv, dependencies, data
source bloc1_2/.venv/bin/activate
cd bloc1_2
python train.py                    # produces model.pkl
python api.py                      # then http://127.0.0.1:8000/docs
```

`setup.sh` drops the 20,000-transaction sample under the `data/creditcard.csv`
name the code expects hard-coded, and never overwrites a file already there.
To work on the full dataset, put it in that place yourself before training.

`model.pkl` is not versioned: regenerate it with `python train.py`. That is
deliberate — a `.pkl` built with a different scikit-learn version than yours
does not reload reliably. `requirements.txt` pins the versions so that
everyone produces the same one.

The `curl` commands for querying the API are in `commandes.md`.

## 3. Ce qu'on doit voir

Mesuré le 2026-08-05, macOS arm64 (Darwin 24.6.0), Python 3.11, sur
l'échantillon de 20 000 transactions.

`python train.py` tourne en une trentaine de secondes et affiche :

```
20000 transactions, dont 35 fraudes (0.175%)

=== Evaluation sur le jeu de test (20%) ===
              precision    recall  f1-score   support

     normale       1.00      1.00      1.00      3993
      fraude       1.00      0.57      0.73         7

    accuracy                           1.00      4000

Modele sauvegarde : model.pkl (0.1 Mo)
Features attendues (30) : ['Time', 'V1', ..., 'Amount']
```

Sept fraudes seulement dans le jeu de test : un rappel de 0,57 signifie quatre
sur sept. Sur le dataset complet les chiffres montent, et le cours donne les
siens.

`python api.py` affiche `Modele charge : 30 features attendues` avant
`Application startup complete` — c'est le `lifespan` qui a fait son travail.

Les quatre vérifications qui comptent :

| Appel | Réponse attendue |
|---|---|
| `GET /` | `{"status":"ok","modele_charge":true}` |
| `GET /features` | les 30 colonnes, `Time` en premier, `Amount` en dernier |
| `POST /predict` avec `exemple_fraude.json` | `{"fraude":true,"probabilite_fraude":0.79}` |
| `POST /predict` avec `{"Time": 0.0}` | `422`, listant les 29 champs manquants |

`/openapi.json` confirme trois routes : `/`, `/features`, `/predict`.

Sur `/docs`, le formulaire `POST /predict` est déjà rempli avec une vraie
fraude : *Try it out* puis *Execute* suffit, sans fabriquer un JSON de trente
champs à la main.

### 3. What you should see

Measured on 2026-08-05, macOS arm64 (Darwin 24.6.0), Python 3.11, on the
20,000-transaction sample.

`python train.py` runs in about thirty seconds and prints:

```
20000 transactions, dont 35 fraudes (0.175%)

=== Evaluation sur le jeu de test (20%) ===
              precision    recall  f1-score   support

     normale       1.00      1.00      1.00      3993
      fraude       1.00      0.57      0.73         7

    accuracy                           1.00      4000

Modele sauvegarde : model.pkl (0.1 Mo)
Features attendues (30) : ['Time', 'V1', ..., 'Amount']
```

Only seven frauds in the test set: a recall of 0.57 means four out of seven.
On the full dataset the figures rise, and the course gives its own.

`python api.py` prints `Modele charge : 30 features attendues` before
`Application startup complete` — that is `lifespan` having done its job.

The four checks that matter:

| Call | Expected response |
|---|---|
| `GET /` | `{"status":"ok","modele_charge":true}` |
| `GET /features` | the 30 columns, `Time` first, `Amount` last |
| `POST /predict` with `exemple_fraude.json` | `{"fraude":true,"probabilite_fraude":0.79}` |
| `POST /predict` with `{"Time": 0.0}` | `422`, listing the 29 missing fields |

`/openapi.json` confirms three routes: `/`, `/features`, `/predict`.

On `/docs`, the `POST /predict` form is already filled with a real fraud case:
*Try it out* then *Execute* is enough, with no thirty-field JSON to build by
hand.
