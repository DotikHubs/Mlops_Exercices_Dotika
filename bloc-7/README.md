# Bloc 7 — Kubernetes

## 1. Ce que ce bloc ajoute

Jusqu'ici, le conteneur du bloc 4 tournait seul, ou à trois via
`docker-compose`, sur une seule machine : si le processus meurt, personne
ne le relève ; si la charge grimpe, personne n'ajoute de réplica ; si un
nouveau modèle plante, il plante pour tous les appelants d'un coup. Ce bloc
fait passer l'API sous orchestrateur — un cluster `kind` local — avec des
sondes qui distinguent démarrage, disponibilité et vivacité, un
autoscaler, un déploiement canari, et une chaîne d'observation complète
(métriques, dashboard, alerte).

- `k8s/configmap.yaml` — sort `MLFLOW_TRACKING_URI` de l'image : l'adresse
  de l'hôte **vue depuis un pod** n'est ni `localhost` (c'est le pod
  lui-même) ni `host.docker.internal` (inconnu du DNS du cluster, macOS
  compris — le site est explicite là-dessus) mais la passerelle du réseau
  docker que `kind` crée pour son cluster, mesurée avec
  `docker network inspect kind -f '{{(index .IPAM.Config 0).Gateway}}'`.
  Le site produit ce fichier par un heredoc **non quoté** : la variable
  `$GW` s'y résout à la création du cluster, sur la machine de chacun.
  Il n'y a donc pas de contenu figé unique à recopier — le fichier commité
  ici porte la valeur que le site documente comme **typique**
  (`172.18.0.1`), avec un commentaire qui dit explicitement de la
  recalculer avant d'appliquer le manifeste sur un cluster réel.
- `k8s/deployment.yaml` — 3 réplicas de `fraud-api:0.1`, et les trois
  sondes enseignées, telles quelles :
  - `startupProbe` : 60 tentatives, toutes les 2 s (`failureThreshold: 60`,
    `periodSeconds: 2`) — laisse au conteneur le temps de charger le
    modèle sans que les deux autres sondes ne le tuent pendant ce temps ;
  - `readinessProbe` : 3 échecs, toutes les 5 s — sort le pod du `Service`
    sans le redémarrer ;
  - `livenessProbe` : 3 échecs, toutes les 10 s — redémarre le conteneur ;
  - `lifecycle.preStop` (`sleep 5`) et `terminationGracePeriodSeconds: 30` —
    laisse le temps de drainer les requêtes en vol avant le `SIGTERM`.
  - `imagePullPolicy: Never` : l'image vient de `kind load
    docker-image`, jamais d'un registre.
- `k8s/service.yaml` — un `Service` `ClusterIP` standard, port 80 vers le
  conteneur 8000.
- `k8s/deployment-canary.yaml` — la même forme que `deployment.yaml`, un
  seul réplica, `track: canary` face aux trois `track: stable`, pour
  observer la répartition du trafic avant de promouvoir ou de retirer.
- `k8s/prometheus.yaml` — `ConfigMap` (scrape 15 s sur `fraud-api:80/metrics`)
  + `Deployment` + `Service`, la chaîne de collecte minimale.
- `k8s/grafana.yaml` — cinq objets : datasource Prometheus, provider de
  dashboard, le dashboard JSON à deux étages (infra : débit, p95 ; modèle :
  verdicts par seconde, ratio d'alerte), une règle d'alerte (`fraud-alert-rate`,
  seuil `> 0.5`, `for: 0s`) et le `Deployment`/`Service` Grafana
  (admin anonyme activé, mot de passe `admin` — un cluster local jetable,
  jamais exposé).
  L'autoscaler (`min 3`, `max 6`, cible CPU `60 %`) n'a **pas** de manifeste
  associé : le site le crée par une commande impérative,
  `kubectl autoscale deployment fraud-api --cpu-percent=60 --min=3 --max=6`,
  après avoir installé `metrics-server` — ce n'est donc pas l'un des six
  fichiers de `k8s/`, et ce dépôt ne l'invente pas sous forme de manifeste.
- `src/serve/app.py` — gagne `/metrics`, exactement où le site le place :
  `Instrumentator().instrument(app).expose(app)` juste après
  `app = FastAPI(...)`, puis un compteur métier,
  `Counter("fraud_verdicts_total", ..., ["verdict"])`, incrémenté dans
  `as_verdict()` avant le retour. C'est le contrôle symétrique du bloc 3 :
  là-bas, `/metrics` ne devait **pas** exister ; ici il doit répondre —
  voir § 3.
- `requirements.txt` — reçoit les deux lignes que l'instrumentation exige,
  épinglées comme le reste : `prometheus-fastapi-instrumentator==7.0.0` et
  `prometheus-client==0.21.1`.
- `scripts/check_drift.py` — compare une distribution de scores récents à
  une distribution de référence par test de Kolmogorov-Smirnov
  (`scipy.stats.ks_2samp`), et sort en erreur (`exit 1`) si `p < 0.05`.
- `docs/postmortem.md` — le gabarit du site (incident, détection,
  diagnostic, fix, ce qu'on change), **non rempli** ici : le site demande
  de remplacer chaque question par sa propre réponse après avoir vécu
  l'incident (ou le drill de rollback des étapes 19-20) sur un vrai
  cluster. Ce dépôt n'en a monté aucun — voir § 3 — donc aucune ligne n'a
  été remplacée, pour ne pas inventer un incident qui n'a pas eu lieu.

Cinq des six manifestes (`deployment.yaml`, `service.yaml`,
`deployment-canary.yaml`, `prometheus.yaml`, `grafana.yaml`) sont recopiés
**mot pour mot** depuis les heredocs du site — `diff` confirmé vide contre
`ref/k8s/` fourni pour cette tâche. Seul `configmap.yaml` diffère de ce
`ref/` : celui-ci porte `host.docker.internal`, une valeur que le site
lui-même écarte explicitement (« inconnu du DNS du cluster, macOS compris »)
— sur cette divergence, le site l'emporte, comme convenu.

## 2. Comment le lancer

```bash
cd ~/Mlops_Exercices_Dotika
./setup.sh bloc-7
```

Comme aux blocs 5 et 6, la dernière étape de `setup.sh`
(`python -m src.train.train`) échoue si rien n'écoute sur
`http://127.0.0.1:5000` — hérité, pas introduit par ce bloc. `setup.sh`
crée quand même le venv et installe `requirements.txt` (instrumentator et
prometheus-client compris) avant d'échouer sur cette dernière étape.

Comme au bloc 6, `data/` est vide à ce stade dans ce dépôt d'exercices :
`data/sample.csv` n'est versionné **qu'à la racine**, et le `.gitignore`
racine exclut ses copies dans les dossiers de bloc. Pour rejouer les
vérifications ci-dessous, il faut le reconstituer localement (jamais
commité depuis `bloc-7/`) :

```bash
cd bloc-7 && source .venv/bin/activate
cp ../data/sample.csv data/sample.csv        # échantillon du socle, jamais commité ici
python -m scripts.make_ci_model               # le modèle-témoin que /health charge en fallback
pip install pytest httpx                      # absents de requirements.txt depuis le bloc 4
pytest -q
```

Pour `/metrics` :

```bash
uvicorn src.serve.app:app --port 8001 &
sleep 4
curl -s localhost:8001/metrics | head -5
curl -s -X POST localhost:8001/predict -H "Content-Type: application/json" \
  -d '{"time": 3600, "amount": 129.90, "v14": -8.31, "v12": -5.20}'
curl -s localhost:8001/metrics | grep '^fraud_verdicts_total'
kill %1
```

Pour le capteur de drift (dépendance de développement, absente de
`requirements.txt` comme `pytest`/`ruff`/`httpx` — ce n'est pas du code
servi par l'image) :

```bash
pip install scipy
python - <<'EOF'
import json
import numpy as np
rng = np.random.default_rng(0)
json.dump(rng.beta(2, 20, 1000).tolist(), open("data/reference_scores.json", "w"))
json.dump(rng.beta(4, 10, 500).tolist(), open("data/recent_scores.json", "w"))
EOF
python scripts/check_drift.py
```

Pour la validation des manifestes (`pyyaml` est aussi une dépendance de
développement, absente de `requirements.txt`) :

```bash
pip install pyyaml
python3 -c "
import yaml, pathlib
n = 0
for f in sorted(pathlib.Path('k8s').glob('*.yaml')):
    docs = list(yaml.safe_load_all(f.read_text()))
    print(f.name, len(docs), 'document(s)')
    n += len(docs)
print('total', n)
"
kubectl apply --dry-run=client -f k8s/
```

`kubectl` (client v1.36.1) et `kind` peuvent s'installer avec
`brew install kind kubectl` (macOS) — voir le site pour Linux.

## 3. Ce qu'on doit voir

Vérifié le 2026-07-28, sur ce dépôt (macOS arm64, Python 3.11 dans le
venv du bloc, `data/sample.csv` recopié depuis la racine du dépôt).

```
pytest -q
```
```
5 passed, 15 warnings in 1.75s
```

```
curl -s localhost:8001/metrics | head -5
```
```
# HELP python_gc_objects_collected_total Objects collected during gc
# TYPE python_gc_objects_collected_total counter
python_gc_objects_collected_total{generation="0"} 3556.0
python_gc_objects_collected_total{generation="1"} 3380.0
python_gc_objects_collected_total{generation="2"} 574.0
```
Des métriques Prometheus répondent bien — c'est le contrôle symétrique du
bloc 3, où `/metrics` ne devait **pas** exister. `/health` répond
`{"status":"ok","model_loaded":true,"model_source":"local","model_version":"local-joblib"}`
(pas de registre MLflow joignable ici, comme documenté depuis le bloc 5 —
l'API retombe sur `models/model.joblib`, le modèle-témoin de
`make_ci_model`). Après un appel à `/predict` :
```
curl -s localhost:8001/metrics | grep '^fraud_verdicts_total'
```
```
fraud_verdicts_total{verdict="OK"} 1.0
```

```
python scripts/check_drift.py
```
```
reference: n=1000  mean=0.088  q95=0.198
recent:    n=500  mean=0.287  q95=0.488
KS statistic=0.752  p-value=0.0000
ALERT: score distribution has drifted
```
`exit code: 1` — les deux distributions synthétiques du site (`beta(2,20)`
contre `beta(4,10)`) sont volontairement différentes ; le script est censé
crier, et il crie.

```
python3 -c "import yaml, pathlib; ..."
```
```
configmap.yaml 1 document(s)
deployment-canary.yaml 1 document(s)
deployment.yaml 1 document(s)
grafana.yaml 6 document(s)
prometheus.yaml 3 document(s)
service.yaml 1 document(s)
total 13
```
Les six fichiers se chargent : YAML valide, 13 documents au total.

```
kubectl apply --dry-run=client -f k8s/
```
```
error validating "k8s/configmap.yaml": error validating data: failed to
download openapi: Get "https://127.0.0.1:...": dial tcp ...: connect:
connection refused; if you choose to ignore these errors, turn validation
off with --validate=false
```
(même erreur pour les six fichiers). Même avec `--validate=false`,
`kubectl` tente de joindre l'API du cluster pour la découverte des
ressources et échoue de la même façon — `kubectl --dry-run=client` a
besoin d'un cluster joignable, même côté client, pour reconnaître les
types d'objets. Retenez-le : `--dry-run=client` n'est pas une validation
hors ligne, et il ne remplace pas un cluster.

Pour appliquer ces manifestes, montez le cluster du lab :

```bash
kind create cluster --name mlops
kubectl apply -f k8s/
kubectl get pods -w
```

## 4. Le README du projet

Rien ne change ici depuis le bloc 6 : l'extraction du site ne touche pas
au `README.md` du projet `fraud-detection` à ce bloc. Il contient encore
exactement ceci :

```
# fraud-detection
MLOps training project - real-time card fraud detection.
```
