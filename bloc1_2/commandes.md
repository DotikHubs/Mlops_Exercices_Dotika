# Commandes pour tester l'API

Memo copier-coller. L'API doit tourner dans un autre terminal :

```bash
# La premiere fois seulement : creer l'environnement et installer les dependances
python3.11 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
python train.py                    # produit model.pkl, indispensable avant l'API

# Ensuite, a chaque fois : activer puis lancer
source .venv/bin/activate          # une fois par terminal
python api.py
```

`../setup.sh bloc1_2` fait les quatre premieres lignes d'un coup.

Base URL : `http://127.0.0.1:8000` — doc interactive : http://127.0.0.1:8000/docs

Les probabilites ci-dessous sont celles de l'echantillon de 20 000 transactions
livre par `setup.sh` (mesurees le 2026-08-05, macOS arm64, Python 3.11). Sur le
dataset complet elles different : la meme fraude sort a 0,55. Ce n'est pas une
erreur de votre part.

## L'API repond ?

```bash
curl http://127.0.0.1:8000/
# {"status":"ok","modele_charge":true}
```

## Colonnes attendues par le modele

```bash
curl http://127.0.0.1:8000/features
```

## Predire — depuis les fichiers d'exemple

```bash
curl -X POST http://127.0.0.1:8000/predict \
     -H "Content-Type: application/json" \
     -d @exemple_fraude.json
# {"fraude":true,"probabilite_fraude":0.79}

curl -X POST http://127.0.0.1:8000/predict \
     -H "Content-Type: application/json" \
     -d @exemple_normale.json
# {"fraude":false,"probabilite_fraude":0.0}
```

## Predire — payload inline (transaction normale)

```bash
curl -X POST http://127.0.0.1:8000/predict \
     -H "Content-Type: application/json" \
     -d '{"Time":0.0,"V1":-1.3598,"V2":-0.0728,"V3":2.5363,"V4":1.3782,"V5":-0.3383,
          "V6":0.4624,"V7":0.2396,"V8":0.0987,"V9":0.3638,"V10":0.0908,"V11":-0.5516,
          "V12":-0.6178,"V13":-0.9914,"V14":-0.3112,"V15":1.4682,"V16":-0.4704,
          "V17":0.208,"V18":0.0258,"V19":0.404,"V20":0.2514,"V21":-0.0183,
          "V22":0.2778,"V23":-0.1105,"V24":0.0669,"V25":0.1285,"V26":-0.1891,
          "V27":0.1336,"V28":-0.0211,"Amount":149.62}'
```

## Verifier le cas d'erreur (champ manquant)

```bash
curl -i -X POST http://127.0.0.1:8000/predict \
     -H "Content-Type: application/json" \
     -d '{"Time": 0.0}'
# HTTP/1.1 422 Unprocessable Entity  + la liste des champs manquants
```

## Variantes pratiques

```bash
# Ne garder que la probabilite (necessite jq)
curl -s -X POST http://127.0.0.1:8000/predict \
     -H "Content-Type: application/json" \
     -d @exemple_fraude.json | jq .probabilite_fraude

# Mesurer le temps de reponse
curl -s -o /dev/null -w "%{time_total}s\n" \
     -X POST http://127.0.0.1:8000/predict \
     -H "Content-Type: application/json" \
     -d @exemple_fraude.json

# Faire varier le montant sans reecrire tout le JSON (necessite jq)
jq '.Amount = 5000' exemple_normale.json |
  curl -s -X POST http://127.0.0.1:8000/predict \
       -H "Content-Type: application/json" -d @-
```

## En Python

```python
# pip install requests   (pas dans requirements.txt)
import json, requests

payload = json.load(open("exemple_fraude.json"))
r = requests.post("http://127.0.0.1:8000/predict", json=payload)
print(r.status_code, r.json())
```

## Si ca ne marche pas

```bash
# Le port 8000 est-il deja pris ?
lsof -i :8000

# Regenerer le modele si model.pkl est absent ou corrompu
python train.py
```

Si `import sklearn` ou `import pandas` remonte une erreur numpy
(« numpy.dtype size changed », « _ARRAY_API not found »), c'est que les paquets
viennent d'un Python systeme ou numpy et scikit-learn ont ete installes a des
epoques incompatibles. Le venv de la premiere section resout le probleme :
`requirements.txt` epingle un jeu de versions coherent entre elles.
