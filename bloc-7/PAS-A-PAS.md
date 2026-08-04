# Bloc 6 · le pas à pas, étape par étape

> **Fichier généré** depuis `bloc-7.html` du site, qui reste la source de vérité du lab. Ne pas l'éditer à la main : il est réécrit en entier à chaque passage.

Les 21 étapes du bloc Kubernetes, commande par commande. Chaque charnière « Au clavier » du deck ouvre directement sur son étape.

<a id="lab-1"></a>

## 1. Installer kind et kubectl

kind (« Kubernetes in Docker ») fait tourner un vrai cluster dans des conteneurs Docker — parfait pour apprendre sans facture cloud. kubectl est la télécommande universelle de n'importe quel cluster Kubernetes.

```bash
# macOS
brew install kind kubectl

# Linux
curl -Lo ./kind https://kind.sigs.k8s.io/dl/v0.23.0/kind-linux-amd64
chmod +x ./kind
sudo mv ./kind /usr/local/bin/kind
curl -LO https://dl.k8s.io/release/v1.30.0/bin/linux/amd64/kubectl
chmod +x kubectl
sudo mv kubectl /usr/local/bin/kubectl

kind version
kubectl version --client
```

**Ce que fait chaque commande**

- `brew install kind kubectl` — Sur macOS, Homebrew installe les deux binaires d'un coup. Sous Linux, on les télécharge à la main — mêmes outils, plus d'étapes.
- `curl -Lo ./kind <url>` — Télécharge le fichier. `-L` suit les redirections (sans lui on récupère une page « moved », pas le binaire), `-o` choisit le nom local.
- `curl -LO <url>` — Même chose, mais `-O` (lettre O) garde le nom du fichier distant au lieu de l'inventer.
- `chmod +x ./kind` — Rend le fichier exécutable. Un binaire téléchargé arrive sans ce droit : sans `chmod`, « Permission denied ».
- `sudo mv ./kind /usr/local/bin/kind` — Range le binaire dans un dossier du PATH, pour l'appeler de n'importe où. `sudo` parce que ce dossier est système.
- `kubectl version --client` — `--client` n'affiche que la version du binaire local, sans essayer de joindre un cluster — pratique quand il n'y en a pas encore.

> Vous devriez voir : kind v0.23.x (ou plus récent) et la version client de kubectl, sans erreur.

<a id="lab-2"></a>

## 2. Créer le cluster local

Une seule commande crée un nœud Kubernetes complet dans un conteneur et configure kubectl pour lui parler.

```bash
kind create cluster --name mlops
kubectl get nodes
```

**Ce que fait chaque commande**

- `kind create cluster` — Démarre un conteneur Docker qui contient un Kubernetes complet (API server, scheduler, kubelet) et écrit la config d'accès dans votre ~/.kube/config.
- `--name mlops` — Nomme le cluster. Le contexte kubectl s'appellera `kind-mlops` — et ce nom sera exigé par toutes les commandes `kind` suivantes.
- `kubectl get nodes` — Liste les machines du cluster. Ici une seule : le nœud control-plane, qui fait aussi tourner vos pods.

> Vous devriez voir : un nœud mlops-control-plane en STATUS Ready (comptez 60 à 90 secondes au premier lancement).

<a id="lab-3"></a>

## 3. Reconstruire l'image avec l'app du bloc 4

L'image fraud-api:0.1 bâtie au bloc 3 embarquait l'app à .pkl, qui ignore MLFLOW_TRACKING_URI. Reconstruisez-la avec l'app du bloc 4 (registre + fallback) et le requirements.txt qui contient mlflow — c'est cette image-là que le cluster va charger.

```bash
cd fraud-detection
source .venv/bin/activate
docker build -t fraud-api:0.1 .
```

**Ce que fait chaque commande**

- `source .venv/bin/activate` — Active le venv du dépôt dans ce terminal. Sur la VM Linux de référence, `python` tout court n'existe pas et `pip install` hors venv se heurte à `externally-managed-environment` : le bloc entier tape ensuite du `python` et du `pip`, donc on l'active dès la première commande — et dans chaque nouveau terminal.
- `docker build -t fraud-api:0.1 .` — Reconstruit l'image à partir du Dockerfile. Le même tag écrase l'ancienne image du bloc 3 — c'est voulu.
- `-t fraud-api:0.1` — Donne un nom et une version à l'image. Sans `-t`, elle n'a qu'un identifiant illisible et les manifests ne pourront pas la désigner.
- `.` — Le point n'est pas décoratif : c'est le contexte de build, le dossier envoyé à Docker. Ici le dossier courant, `fraud-detection`.

> Vous devriez voir : le build se terminer sur « naming to docker.io/library/fraud-api:0.1 », et docker images fraud-api afficher un CREATED tout frais.

<a id="lab-4"></a>

## 4. Charger l'image locale dans le cluster

Le cluster kind ne voit pas les images de votre Docker local : il faut les charger explicitement dans ses nœuds. L'oublier est LA cause n° 1 du fameux ImagePullBackOff.

```bash
docker images fraud-api
kind load docker-image fraud-api:0.1 --name mlops
```

**Ce que fait chaque commande**

- `docker images fraud-api` — Liste les images de votre Docker local dont le nom est fraud-api. Vérification avant de charger.
- `kind load docker-image fraud-api:0.1` — Copie l'image depuis votre Docker vers l'intérieur du nœud kind. Le cluster est un autre monde : il ne voit pas vos images tant qu'on ne les y pousse pas.
- `--name mlops` — Précise dans quel cluster charger. Si vous en avez plusieurs et oubliez ce flag, l'image atterrit ailleurs — et le pod reste en ImagePullBackOff.

> Vous devriez voir : l'image fraud-api:0.1 listée par docker images, puis la ligne « Image: "fraud-api:0.1" … loaded » sans erreur.

<a id="lab-5"></a>

## 5. k8s/configmap.yaml — la config hors de l'image

L'URL de MLflow ne vit pas dans l'image : elle vit dans une ConfigMap. Reste à savoir **quelle** adresse y écrire — et c'est là que tout le monde se trompe. Depuis un pod, `localhost` désigne le pod lui-même. Et `host.docker.internal` ne résout pas non plus : ce nom est connu de Docker Desktop, pas du DNS du cluster, et un pod kind ne le voit pas — macOS compris. La seule adresse qui marche est l'**IP de la passerelle du réseau `kind`** (typiquement 172.18.0.1) : la commande ci-dessous la calcule et l'injecte, plutôt que de vous la faire recopier. Gardez le serveur MLflow du bloc 4 allumé en `--host 0.0.0.0` — lié à 127.0.0.1 seulement, il ignorera la passerelle. Et sur macOS, coupez le Récepteur AirPlay : il tient le port 5000 (bloc 3). **Puis vérifiez que les pods l'atteignent vraiment** : dès l'étape 7, `model_source` dans `/health` doit dire `registry`. S'il dit `local`, la résolution a échoué et le fallback a avalé l'erreur en silence.

```bash
mkdir -p k8s

# the address of the host, SEEN FROM A POD. Not localhost (that is the pod),
# not host.docker.internal (unknown to the cluster DNS, macOS included):
# the gateway of the docker network kind runs on.
GW=$(docker network inspect kind -f '{{(index .IPAM.Config 0).Gateway}}')
echo "kind gateway: $GW"        # typically 172.18.0.1

# unquoted EOF here, on purpose: $GW must be expanded NOW, into the file
cat > k8s/configmap.yaml <<EOF
apiVersion: v1
kind: ConfigMap
metadata:
  name: fraud-api-config
data:
  MLFLOW_TRACKING_URI: "http://${GW}:5000"
EOF
cat k8s/configmap.yaml           # read it back: an IP, not a name
kubectl apply -f k8s/configmap.yaml
```

**Ce que fait chaque commande**

- `mkdir -p k8s` — Crée le dossier. `-p` ne râle pas s'il existe déjà et crée les parents manquants au passage.
- `docker network inspect kind -f '…Gateway'` — L'adresse de votre machine **vue depuis un pod**. kind fait tourner le cluster dans des conteneurs branchés sur un réseau Docker nommé `kind` ; la passerelle de ce réseau est le seul point d'entrée vers l'hôte qui soit routable depuis un pod. `localhost` y désigne le pod, et `host.docker.internal` n'y résout pas — c'est un nom de Docker Desktop, que le DNS du cluster ne connaît pas.
- `cat > fichier <<EOF … EOF` — Écrit tout ce qui suit dans le fichier jusqu'au marqueur EOF. Ici le marqueur est **sans quotes**, à l'inverse des autres étapes : le shell doit remplacer `${GW}` par l'IP calculée avant d'écrire. Avec `'EOF'`, la ConfigMap contiendrait la chaîne `${GW}` et les pods chercheraient un hôte de ce nom.
- `kubectl apply -f k8s/configmap.yaml` — Envoie le fichier au cluster : crée l'objet s'il n'existe pas, le met à jour sinon. C'est la commande déclarative de base.
- `kind: ConfigMap` — Un simple porte-clés de configuration. On y met ce qui change d'un environnement à l'autre, pour ne jamais reconstruire l'image juste parce qu'une URL a bougé.

> Vous devriez voir : `kind gateway: 172.18.0.1` (ou une autre IP en 172.x), puis le YAML relu avec `MLFLOW_TRACKING_URI: "http://172.18.0.1:5000"` — **une IP, pas un nom** — et enfin configmap/fraud-api-config created (ou configured si vous rejouez l'étape). Si `GW` ressort vide, le réseau `kind` n'existe pas : le cluster de l'étape 2 n'est pas démarré.

<a id="lab-6"></a>

## 6. k8s/deployment.yaml — 3 réplicas et les trois sondes

Le contrat complet : 3 réplicas, ressources bornées, et les trois probes. La startupProbe est généreuse (60 × 2 s = 120 s de grâce) parce que le modèle est long à charger — sans elle, la liveness tue le pod avant la fin du chargement, en boucle. Gardez le serveur MLflow du bloc 4 allumé : les pods chargent le modèle au démarrage.

```bash
cat > k8s/deployment.yaml <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: fraud-api
  labels:
    app: fraud-api
spec:
  replicas: 3
  selector:
    matchLabels:
      app: fraud-api
      track: stable
  template:
    metadata:
      labels:
        app: fraud-api
        track: stable
    spec:
      terminationGracePeriodSeconds: 30
      containers:
        - name: fraud-api
          image: fraud-api:0.1
          imagePullPolicy: Never
          ports:
            - containerPort: 8000
          env:
            - name: MLFLOW_TRACKING_URI
              valueFrom:
                configMapKeyRef:
                  name: fraud-api-config
                  key: MLFLOW_TRACKING_URI
          resources:
            requests:
              cpu: 250m
              memory: 512Mi
            limits:
              cpu: 500m
              memory: 1Gi
          lifecycle:
            preStop:
              exec:
                command: ["sh", "-c", "sleep 5"]   # drain before SIGTERM
          startupProbe:
            httpGet:
              path: /health
              port: 8000
            failureThreshold: 60
            periodSeconds: 2
          readinessProbe:
            httpGet:
              path: /health
              port: 8000
            periodSeconds: 5
            failureThreshold: 3
          livenessProbe:
            httpGet:
              path: /health
              port: 8000
            periodSeconds: 10
            failureThreshold: 3
EOF
kubectl apply -f k8s/deployment.yaml
```

**Ce que fait chaque commande**

- `replicas: 3` — L'état désiré : trois copies du pod en permanence. Kubernetes le maintiendra tout seul, quoi qu'il arrive.
- `imagePullPolicy: Never` — Interdit d'aller chercher l'image sur Docker Hub. Obligatoire ici : l'image n'existe que dans le nœud, chargée par `kind load`.
- `requests / limits` — `requests` = ce qui est réservé pour placer le pod (250m = un quart de cœur). `limits` = le plafond : au-delà, le CPU est bridé et la mémoire tue le conteneur.
- `preStop: sleep 5` — Les trois lignes qui rendent « sans coupure » vrai. À l'arrêt, Kubernetes retire le pod des endpoints **et** lui envoie SIGTERM en parallèle : sans délai, les connexions en vol tombent. Le `sleep 5` laisse le Service se mettre à jour avant que le processus ne s'arrête. Mesuré sur ce cluster : **224 requêtes perdues sans, 0 avec**, à charge identique.
- `startupProbe` — Donne au démarrage lent le temps de finir : 60 essais × 2 s = 120 s de grâce — de quoi couvrir les 30 à 90 s que ce bloc annonce lui-même pour charger un modèle. Tant qu'elle n'a pas réussi, les deux autres sondes sont suspendues.
- `readinessProbe` — « Puis-je recevoir du trafic ? » Si elle échoue, le pod est retiré du Service mais reste vivant. Elle est **nécessaire** au rolling update sans coupure — mais pas suffisante : mesuré sur ce cluster, un rollout sous trafic sans `preStop` perd **224 requêtes sur 33 583** (0,67 %). Le pod cesse d'accepter des connexions avant d'avoir quitté les endpoints du Service.
- `livenessProbe` — « Suis-je encore en vie ? » Si elle échoue, le pod est tué et recréé. À manier avec la startupProbe, sinon elle tue pendant le chargement du modèle — en boucle.
- `configMapKeyRef` — Injecte une clé de la ConfigMap comme variable d'environnement du conteneur. La config entre dans le pod sans jamais entrer dans l'image.

> Vous devriez voir : deployment.apps/fraud-api created.

<a id="lab-7"></a>

## 7. k8s/service.yaml — le standard, puis le premier appel

Le Service sélectionne `app: fraud-api` sans regarder `track` — ce détail servira au canary. On observe les pods démarrer, puis on appelle l'API servie par le cluster.

```bash
cat > k8s/service.yaml <<'EOF'
apiVersion: v1
kind: Service
metadata:
  name: fraud-api
spec:
  type: ClusterIP
  selector:
    app: fraud-api
  ports:
    - port: 80
      targetPort: 8000
EOF
kubectl apply -f k8s/service.yaml
kubectl get pods -w
# Ctrl-C once the 3 pods are Running and READY 1/1, then FREE PORT 8000:
# block 3's compose still holds it, and a port-forward that fails in the
# background fails SILENTLY - the curl below would answer 200 from block 3.
pkill -f "port-forward" || true
docker compose down 2>/dev/null || true
kubectl port-forward service/fraud-api 8000:80 &
sleep 2
curl -s http://localhost:8000/health
```

**Ce que fait chaque commande**

- `type: ClusterIP` — Une adresse stable interne au cluster : les pods vont et viennent, le nom `fraud-api` ne bouge pas. Non joignable depuis l'extérieur — d'où le port-forward.
- `port: 80 / targetPort: 8000` — On appelle le Service sur 80, il transmet au port 8000 du conteneur. Deux numéros différents, deux rôles différents.
- `kubectl get pods -w` — `-w` pour « watch » : la commande ne rend pas la main et affiche chaque changement d'état en direct. On sort au Ctrl-C.
- `pkill -f "port-forward"` — Tue les tunnels laissés ouverts par une session précédente. Deux `port-forward` sur le même port ne cohabitent pas : le second échoue, et comme il est lancé avec `&`, il échoue **sans un mot**. Le `|| true` évite que la commande sorte en erreur quand il n'y avait rien à tuer.
- `docker compose down` — Le vrai coupable du port 8000 : le `docker compose up` du bloc 3, que rien n'a jamais arrêté. Il publie 8000 et répond 200 — avec l'API du bloc 3 et son **ancien modèle**. Sans cette ligne, le curl suivant valide un conteneur qui n'a rien à voir avec le cluster.
- `kubectl port-forward service/fraud-api 8000:80 &` — Ouvre un tunnel de votre localhost:8000 vers le port 80 du Service. Le `&` final le renvoie en arrière-plan pour récupérer le terminal.
- `curl -s http://localhost:8000/health` — `-s` pour « silent » : masque la barre de progression et ne laisse que la réponse JSON.

> Vous devriez voir : les 3 pods passer de ContainerCreating à Running 1/1, puis le JSON de /health avec `"status":"ok"` **et `"model_source":"registry"`** — servi depuis le cluster, avec le modèle du registre. Si `model_source` dit `local`, les pods n'atteignent pas MLflow : reprenez l'IP de passerelle à l'étape 5, sinon tout le rollback modèle de l'étape 20 sera joué pour rien.

<a id="lab-8"></a>

## 8. Le self-healing, de vos propres yeux

Tuez un pod : le Deployment constate l'écart avec l'état désiré (3 réplicas) et en recrée un, sans vous demander la permission. C'est l'idée déclarative en action.

```bash
kubectl get pods
kubectl delete pod $(kubectl get pods -l app=fraud-api -o jsonpath='{.items[0].metadata.name}')
kubectl get pods
```

**Ce que fait chaque commande**

- `kubectl delete pod <nom>` — Supprime le pod pour de bon. Le Deployment, lui, voit qu'il n'en reste que 2 sur 3 et en relance un immédiatement.
- `-l app=fraud-api` — Filtre par label. C'est le langage de Kubernetes : on ne désigne pas les objets par leur nom, on les sélectionne par étiquette.
- `-o jsonpath='{.items[0].metadata.name}'` — Extrait le nom du premier pod de la liste, en brut. Le `$(...)` autour injecte ce nom directement dans la commande delete.

> Vous devriez voir : le pod supprimé disparaît et un remplaçant avec un AGE de quelques secondes apparaît — toujours 3 réplicas.

<a id="lab-9"></a>

## 9. Le canary : 1 réplica de la v0.2 face à 3 stables

Construisez la v0.2 (le contenu peut être identique — c'est le mécanisme qu'on observe), chargez-la dans kind, puis déployez-la en canary : mêmes labels `app=fraud-api`, mais `track=canary`. Le Service route vers les 4 pods → le canary reçoit ~25 % du trafic.

```bash
docker build -t fraud-api:0.2 .
kind load docker-image fraud-api:0.2 --name mlops
cat > k8s/deployment-canary.yaml <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: fraud-api-canary
  labels:
    app: fraud-api
spec:
  replicas: 1
  selector:
    matchLabels:
      app: fraud-api
      track: canary
  template:
    metadata:
      labels:
        app: fraud-api
        track: canary
    spec:
      terminationGracePeriodSeconds: 30
      containers:
        - name: fraud-api
          image: fraud-api:0.2
          imagePullPolicy: Never
          ports:
            - containerPort: 8000
          env:
            - name: MLFLOW_TRACKING_URI
              valueFrom:
                configMapKeyRef:
                  name: fraud-api-config
                  key: MLFLOW_TRACKING_URI
          resources:
            requests:
              cpu: 250m
              memory: 512Mi
            limits:
              cpu: 500m
              memory: 1Gi
          lifecycle:
            preStop:
              exec:
                command: ["sh", "-c", "sleep 5"]   # drain before SIGTERM
          startupProbe:
            httpGet:
              path: /health
              port: 8000
            failureThreshold: 60
            periodSeconds: 2
          readinessProbe:
            httpGet:
              path: /health
              port: 8000
            periodSeconds: 5
            failureThreshold: 3
          livenessProbe:
            httpGet:
              path: /health
              port: 8000
            periodSeconds: 10
            failureThreshold: 3
EOF
kubectl apply -f k8s/deployment-canary.yaml
kubectl get pods -l app=fraud-api
```

**Ce que fait chaque commande**

- `docker build -t fraud-api:0.2 .` — Nouvelle version, nouveau tag. Le contenu peut être identique : c'est le mécanisme de bascule qu'on observe, pas le code.
- `kind load docker-image fraud-api:0.2` — Chaque nouvelle image doit être rechargée dans le cluster. Le réflexe à prendre : build, puis load — jamais l'un sans l'autre.
- `labels app: fraud-api + track: canary` — Le pod porte les deux étiquettes. Le Service ne regarde que `app` : il l'attrape donc avec les stables, sans rien changer au Service.
- `selector.matchLabels track: canary` — Le Deployment canary, lui, ne gère que ses propres pods. Sans le `track`, les deux Deployments se disputeraient les mêmes pods.
- `replicas: 1` — Un canary contre trois stables : un pod sur quatre, soit environ 25 % du trafic. La dose de risque se règle avec ce chiffre.
- `replicas: 1 → ~25 %` — En production réelle, la bonne dose de départ est 5 % — c'est ce qu'enseigne le cours. Ici, la granularité vient du nombre de pods : à 4 pods, un pod vaut 25 %, et descendre à 5 % demanderait 20 réplicas, hors de portée d'un kind local. On garde donc ~25 % : le mécanisme est identique, seule la dose change.

> Vous devriez voir : 4 pods Running — 3 fraud-api (v0.1) et 1 fraud-api-canary (v0.2).

<a id="lab-10"></a>

## 10. Observer la répartition du trafic

Envoyez 40 requêtes depuis l'intérieur du cluster (on vise /docs, que les probes ne touchent pas, pour un comptage propre), puis comptez ce qui est arrivé au canary dans ses logs.

```bash
kubectl run traffic --rm -it --restart=Never --image=busybox -- /bin/sh -c 'for i in $(seq 1 40); do wget -q -O /dev/null http://fraud-api/docs; done; echo done'
kubectl logs deployment/fraud-api-canary | grep -c 'GET /docs'
```

**Ce que fait chaque commande**

- `kubectl run traffic --image=busybox` — Lance un pod jetable dans le cluster. Indispensable : le Service ClusterIP n'existe pas depuis votre machine, seulement de l'intérieur.
- `--rm -it` — `--rm` supprime le pod dès la fin de la commande, `-it` attache votre terminal pour voir la sortie en direct.
- `--restart=Never` — Crée un simple Pod, pas un Job qui relancerait la boucle. Sans ce flag, votre test de trafic tournerait en rond.
- `-- /bin/sh -c '…'` — Le double tiret sépare les options de kubectl de la commande à exécuter dans le conteneur. Tout ce qui suit appartient à busybox.
- `grep -c 'GET /docs'` — `-c` compte les lignes correspondantes au lieu de les afficher. Le résultat est le nombre de requêtes tombées sur le canary.

> Vous devriez voir : « done », puis un compte autour de 10 — 1 pod sur 4, soit ~25 % du trafic réel sur la nouvelle version.

<a id="lab-11"></a>

## 11. Promouvoir (rolling update) — ou retirer

Les métriques tiennent ? Promotion : le Deployment stable passe en v0.2 par rolling update — un pod remplacé à la fois, jamais sous l'effectif — puis le canary est retiré. Si ça s'était mal passé : `kubectl delete -f k8s/deployment-canary.yaml` seul, et retour instantané à 100 % v0.1.

```bash
kubectl set image deployment/fraud-api fraud-api=fraud-api:0.2
kubectl rollout status deployment/fraud-api
kubectl delete -f k8s/deployment-canary.yaml
kubectl get deployment fraud-api -o wide
```

**Ce que fait chaque commande**

- `kubectl set image deployment/fraud-api fraud-api=fraud-api:0.2` — Change l'image en place. La syntaxe est `nom_du_conteneur=image` — les deux s'appellent fraud-api ici, d'où la répétition.
- `kubectl rollout status` — Bloque le terminal jusqu'à la fin du déploiement et sort en erreur s'il échoue. C'est la commande à mettre dans une CI.
- `kubectl delete -f k8s/deployment-canary.yaml` — Supprime exactement ce que le fichier décrit. Jouée seule, cette commande est aussi votre rollback : retour à 100 % de stable.
- `-o wide` — Ajoute des colonnes à la sortie, dont IMAGES — la façon la plus rapide de vérifier quelle version tourne vraiment.

> Vous devriez voir : « deployment "fraud-api" successfully rolled out », le canary supprimé, et la colonne IMAGES affichant fraud-api:0.2.

<a id="lab-12"></a>

## 12. Installer metrics-server (prérequis du HPA)

Le HPA a besoin de mesures CPU. Sur kind, metrics-server refuse les certificats des kubelets — le patch `--kubelet-insecure-tls` est le réglage standard pour un cluster local.

```bash
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml
kubectl patch -n kube-system deployment metrics-server --type=json \
  -p '[{"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--kubelet-insecure-tls"}]'
kubectl -n kube-system rollout status deployment/metrics-server
kubectl top nodes
```

**Ce que fait chaque commande**

- `kubectl apply -f https://…/components.yaml` — `-f` accepte une URL aussi bien qu'un fichier local. Kubernetes télécharge le manifest et l'applique.
- `kubectl patch --type=json` — Modifie un objet déjà déployé sans réécrire tout son YAML. Le `-` à la fin du `path` veut dire « ajoute à la fin de cette liste ».
- `--kubelet-insecure-tls` — Demande à metrics-server d'accepter les certificats auto-signés des kubelets de kind. Réglage de labo — jamais en production.
- `kubectl top nodes` — Affiche la consommation CPU / mémoire réelle. Ne fonctionne que si metrics-server tourne : c'est le test que le HPA aura ses chiffres.

> Vous devriez voir : le tableau CPU / MEMORY du nœud. Si « Metrics API not available », attendez 30 s et relancez kubectl top nodes.

<a id="lab-13"></a>

## 13. Le HPA, observé en montée et en descente

Déclarez l'élastique (3 à 6 réplicas, cible 60 % de CPU), générez de la charge, et regardez. Si TARGETS ne décolle pas, lancez un second pod de charge (load2). La redescente, elle, prend ~5 minutes : l'HPA est prudent par conception.

```bash
kubectl autoscale deployment fraud-api --cpu-percent=60 --min=3 --max=6
kubectl run load --image=busybox -- /bin/sh -c "while true; do wget -qO- http://fraud-api/health; done"
kubectl get hpa fraud-api -w
# Ctrl-C once REPLICAS goes above 3 - but LEAVE the load running:
# step 15 needs it to perform a rolling update under real traffic.

# TARGETS still under 60% after two minutes? Ctrl-C, add a second
# generator, and watch again. Both stay up until step 15.
kubectl run load2 --image=busybox -- /bin/sh -c "while true; do wget -qO- http://fraud-api/health; done"
kubectl get hpa fraud-api -w
```

**Ce que fait chaque commande**

- `kubectl autoscale deployment fraud-api` — Crée un HPA, l'objet qui ajuste le nombre de réplicas tout seul. Raccourci d'un manifest qu'on n'a pas besoin d'écrire ici.
- `--cpu-percent=60` — La cible : 60 % non pas du cœur entier, mais de la `request` du pod (250m) — soit 150m. C'est le piège classique de lecture.
- `--min=3 --max=6` — Les bornes de l'élastique. Le max protège votre cluster : sans lui, une boucle de charge pourrait le remplir entièrement.
- `kubectl run load --image=busybox -- sh -c "while true; do …"` — Un pod qui martèle /health en boucle infinie pour faire monter le CPU. Aucun `--rm` ici : il faut le supprimer à la main.
- `kubectl run load2 …` — Un second générateur, identique au premier. Un seul pod busybox ne suffit pas toujours à pousser trois réplicas au-dessus de 150 milli-cœurs : sur une machine rapide, TARGETS plafonne à 20-30 % et l'HPA ne bouge jamais. Deux pods doublent la pression — et ils s'appellent `load` et `load2`, les deux noms que le nettoyage de l'étape 15 supprime.
- `LEAVE the load running` — On ne coupe pas : le générateur reste allumé jusqu'à l'étape 15, qui fera un rolling update **sous trafic réel** — c'est la promesse du rolling update, et c'est la seule façon de mesurer si la mise à jour coupe vraiment. Bonus : la descente de l'HPA (~5 min de calme avant de réduire) s'observera pendant que vous avancez.

> Vous devriez voir : TARGETS grimper au-dessus de 60 % et REPLICAS passer de 3 à 4-6 ; après suppression de la charge, retour à 3 au bout de quelques minutes.

<a id="lab-14"></a>

## 14. Exposer /metrics : les métriques infra, puis les métriques modèle

Deux niveaux de mesure. L'instrumentator publie `/metrics` avec les métriques **infra** — débit, latence, codes HTTP — sans toucher à vos routes. Puis on ajoute un compteur **métier** : combien de verdicts ALERT contre OK. C'est la différence entre surveiller le serveur et surveiller le **modèle**.

```bash
cd fraud-detection
source .venv/bin/activate

# requirements.txt: add these lines - pinned like the rest
prometheus-fastapi-instrumentator==7.0.0
prometheus-client==0.21.1

# src/serve/app.py: infra metrics, right after "app = FastAPI(...)"
from prometheus_fastapi_instrumentator import Instrumentator

Instrumentator().instrument(app).expose(app)

# src/serve/app.py: a business metric - count verdicts by type
from prometheus_client import Counter

VERDICTS = Counter("fraud_verdicts_total", "Model verdicts served", ["verdict"])

# in as_verdict(), increment before returning:
#     verdict = "ALERT" if s >= THRESHOLD else "OK"
#     VERDICTS.labels(verdict=verdict).inc()
#     return {"fraud_score": round(float(s), 4), "verdict": verdict}

pip install -r requirements.txt
python -c "from src.serve.app import app"
```

**Ce que fait chaque commande**

- `source .venv/bin/activate` — Le `pip install` et le `python -c` qui suivent visent le venv du dépôt, pas le Python du système. Nouveau terminal, nouvelle journée : la ligne se retape. Sans elle, sur Ubuntu 24.04, pip répond `externally-managed-environment` et rien ne s'installe.
- `python -c "from src.serve.app import app"` — Le seul contrôle observable à cette étape : si l'import passe sans rien afficher, les deux librairies sont là et l'app démarre. Le cluster, lui, tourne encore l'image 0.2 — `/metrics` n'existera qu'après le build de l'étape 15.
- `prometheus-fastapi-instrumentator` — La librairie qui fait le travail côté infra. Elle doit être dans requirements.txt, sinon l'image reconstruite plantera à l'import.
- `Instrumentator().instrument(app)` — Branche un middleware sur l'app : chaque requête est désormais chronométrée et comptée, sans toucher à vos routes.
- `Counter("fraud_verdicts_total", …, ["verdict"])` — Le compteur métier : une série par valeur de `verdict`. L'instrumentator ne voit que du HTTP — 200 OK ne dit pas si le modèle a crié à la fraude. Ce compteur, si. Il apparaît sur le même `/metrics`.
- `.expose(app)` — Ajoute la route `/metrics` qui publie les compteurs au format texte que Prometheus sait lire. Sans elle, on mesure sans rien montrer.

> Vous devriez voir : `pip install` installer les deux paquets, puis `python -c "from src.serve.app import app"` ne rien afficher du tout — l'import passe, l'instrumentation est en place. C'est **tout** ce qui est observable ici : `/metrics` ne répondra que quand le cluster tournera l'image reconstruite, à l'étape 15.

<a id="lab-15"></a>

## 15. Reconstruire (v0.3), déployer, vérifier /metrics

Le circuit devient un réflexe : build, kind load, set image, rollout. Le port-forward de l'étape 7 tombe pendant le rolling update — c'est normal : rejouez `pkill -f "port-forward"` puis `kubectl port-forward service/fraud-api 8000:80 &` avant les curl, sinon le tunnel mort les fera échouer en silence.

```bash
docker build -t fraud-api:0.3 .
kind load docker-image fraud-api:0.3 --name mlops

# the load from step 13 is still hammering the API: this rollout happens
# UNDER TRAFFIC. A prober counts what gets served and what gets dropped.
kubectl run prober --image=curlimages/curl --restart=Never --command -- \
  sh -c 'ok=0; ko=0; end=$(($(date +%s)+120)); while [ $(date +%s) -lt $end ]; do
    if curl -s -f -m 2 -o /dev/null http://fraud-api/health; then ok=$((ok+1));
    else ko=$((ko+1)); fi; done; echo "ok=$ok ko=$ko"' &

kubectl set image deployment/fraud-api fraud-api=fraud-api:0.3
kubectl rollout status deployment/fraud-api

kubectl wait --for=condition=Ready=false pod/prober --timeout=180s 2>/dev/null
kubectl logs prober            # ok=... ko=0  -> not a single request lost

# the rollout killed the tunnel: rebuild it, or the curls below hit nothing
pkill -f "port-forward" || true
kubectl port-forward service/fraud-api 8000:80 &
sleep 2
curl -s http://localhost:8000/metrics | grep -c '^http_'

# the model storey stays empty until a verdict exists: ask for one, then look
curl -s -X POST http://localhost:8000/predict \
  -H "Content-Type: application/json" \
  -d '{"time": 3600, "amount": 129.90, "v14": -8.31, "v12": -5.20}'
curl -s http://localhost:8000/metrics | grep '^fraud_verdicts_total'

# now you can stop the load generators and the prober
kubectl delete pod load load2 prober --now --ignore-not-found
```

```bash
# and commit it: the CI image must carry /metrics too, or block 7 fails
git add src/serve/app.py requirements.txt k8s/
git commit -m "feat: expose Prometheus metrics, add k8s manifests"
git push
```

**Ce que fait chaque commande**

- `docker build → kind load → set image → rollout status` — Les quatre temps de toute mise à jour ici. En sauter un, c'est déployer une image que le cluster n'a pas, ou croire déployée une image qui ne l'est pas.
- `git push` — Le geste qu'on oublie : jusqu'ici tout le bloc 6 n'a écrit que sur votre disque. Sans ce push, la CI du bloc 5 continue de bâtir l'image GHCR à partir du code de fin de bloc 5 — **sans /metrics** — et la jointure 5 du bloc 7 échouera sur une image qui n'a jamais eu la route.
- `grep -c '^http_'` — Compte les métriques HTTP plutôt que d'afficher les vingt premières lignes : `/metrics` commence par les compteurs Python (gc, process), et un `head -20` ne montrerait aucune ligne `http_`. On compte, c'est vérifiable.
- `kubectl set image … fraud-api:0.3` — Le nouveau tag déclenche à lui seul un rolling update : Kubernetes voit que le pod décrit n'est plus celui qui tourne.
- `curl -X POST … /predict` — Le compteur métier n'existe qu'à partir du **premier verdict** : une série Prometheus naît quand elle est incrémentée, pas quand elle est déclarée. Sans cette prédiction, `grep '^fraud_verdicts_total'` ne renvoie rien — et on croirait l'étape 14 ratée.
- `delete pod load load2 prober --ignore-not-found` — Les trois pods jetables des étapes 13 et 15, supprimés d'un coup. `load2` n'existe que si l'HPA a eu besoin d'un second générateur : `--ignore-not-found` évite l'erreur dans le cas contraire, et `--now` ne laisse pas trente secondes de grâce à un busybox.

> Vous devriez voir : `kubectl logs prober` afficher `ko=0` — **pas une requête perdue** pendant le remplacement des pods sous trafic. C'est le `preStop` qui l'obtient : sans lui, la même mesure donne 224 pertes. Puis un compte non nul de métriques `http_*`. Le format Prometheus commence par les compteurs internes de Python (gc, process) — d'où le `grep` plutôt qu'un `head`, qui ne montrerait que ceux-là. Et enfin, après le POST sur `/predict`, la ligne `fraud_verdicts_total{verdict="OK"} 1.0` (ou `"ALERT"`) : **la première brique de l'étage modèle**, celle que le dashboard de l'étape 17 attend.

<a id="lab-16"></a>

## 16. Prometheus, par manifest minimal

Trois objets dans un seul fichier : la ConfigMap de scrape (toutes les 15 s sur le Service fraud-api), le Deployment, le Service. Pas de Helm, pas de magie — juste du YAML lisible.

```bash
cat > k8s/prometheus.yaml <<'EOF'
apiVersion: v1
kind: ConfigMap
metadata:
  name: prometheus-config
data:
  prometheus.yml: |
    global:
      scrape_interval: 15s
    scrape_configs:
      - job_name: fraud-api
        metrics_path: /metrics
        static_configs:
          - targets: ["fraud-api:80"]
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: prometheus
spec:
  replicas: 1
  selector:
    matchLabels:
      app: prometheus
  template:
    metadata:
      labels:
        app: prometheus
    spec:
      containers:
        - name: prometheus
          image: prom/prometheus:v2.53.0
          args:
            - --config.file=/etc/prometheus/prometheus.yml
          ports:
            - containerPort: 9090
          volumeMounts:
            - name: config
              mountPath: /etc/prometheus
      volumes:
        - name: config
          configMap:
            name: prometheus-config
---
apiVersion: v1
kind: Service
metadata:
  name: prometheus
spec:
  type: ClusterIP
  selector:
    app: prometheus
  ports:
    - port: 9090
      targetPort: 9090
EOF
kubectl apply -f k8s/prometheus.yaml
kubectl rollout status deployment/prometheus
kubectl port-forward service/prometheus 9090:9090 &
```

**Ce que fait chaque commande**

- `scrape_interval: 15s` — Prometheus n'attend pas les métriques : il va les chercher toutes les 15 secondes. C'est le modèle « pull », l'inverse de l'envoi de logs.
- `targets: ["fraud-api:80"]` — On vise le Service — **c'est une simplification, pas la bonne pratique**. Chaque scrape tombe sur un pod tiré au hasard parmi les trois : une seule série mélange des compteurs qui n'ont aucune raison d'être égaux, et Prometheus lit chaque baisse comme une remise à zéro. En production on scrape **par pod** (Service headless, `kubernetes_sd_configs role: pod`, ou un ServiceMonitor). Ici on garde un manifest lisible.
- `---` — Le séparateur YAML : trois objets (ConfigMap, Deployment, Service) dans un seul fichier, appliqués d'un seul `kubectl apply`.
- `volumeMounts + volumes.configMap` — Monte la ConfigMap comme un vrai fichier dans le conteneur. Prometheus attend un prometheus.yml sur le disque, pas une variable d'environnement.
- `kubectl port-forward service/prometheus 9090:9090 &` — Un second tunnel, en parallèle du premier. Deux ports différents : 8000 pour l'API, 9090 pour l'interface de Prometheus.

> Vous devriez voir : sur http://localhost:9090/targets, le job fraud-api en State UP au bout de 15 secondes.

<a id="lab-17"></a>

## 17. Grafana : le dashboard à deux étages, et l'alerte qui part

Prometheus collecte, mais son UI ne raconte rien. Grafana montre — et surtout **alerte**. Un seul manifest, entièrement provisionné : la datasource Prometheus, un dashboard à deux étages (infra + modèle) et une règle d'alerte, tous décrits en YAML, versionnés comme le reste. Rien à cliquer, tout se relit dans Git. Puis on provoque l'alerte : on inonde l'API de transactions frauduleuses, le taux de verdicts ALERT s'envole, et la règle passe en **firing**. C'est la dérive du modèle — ou une attaque — vue depuis la couche métier, pas depuis les codes HTTP.

```bash
cat > k8s/grafana.yaml <<'EOF'
apiVersion: v1
kind: ConfigMap
metadata:
  name: grafana-datasource
data:
  ds.yaml: |
    apiVersion: 1
    datasources:
      - name: Prometheus
        type: prometheus
        uid: prometheus-ds
        access: proxy
        url: http://prometheus:9090
        isDefault: true
---
apiVersion: v1
kind: ConfigMap
metadata:
  name: grafana-dashboard-provider
data:
  provider.yaml: |
    apiVersion: 1
    providers:
      - name: fraud
        orgId: 1
        type: file
        disableDeletion: false
        editable: true
        options:
          path: /var/lib/grafana/dashboards
---
apiVersion: v1
kind: ConfigMap
metadata:
  name: grafana-dashboard-json
data:
  fraud.json: |
    {
      "uid": "fraud-2storey", "title": "Fraud detection - infra & model", "schemaVersion": 39, "version": 1,
      "time": {"from": "now-15m", "to": "now"}, "refresh": "10s",
      "panels": [
        {"id":1,"title":"Infra - request rate (req/s)","type":"timeseries","gridPos":{"h":8,"w":12,"x":0,"y":0},
         "datasource":{"type":"prometheus","uid":"prometheus-ds"},
         "targets":[{"refId":"A","expr":"sum(rate(http_requests_total[1m]))"}]},
        {"id":2,"title":"Infra - p95 latency (s)","type":"timeseries","gridPos":{"h":8,"w":12,"x":12,"y":0},
         "datasource":{"type":"prometheus","uid":"prometheus-ds"},
         "targets":[{"refId":"A","expr":"histogram_quantile(0.95, sum(rate(http_request_duration_seconds_bucket[1m])) by (le))"}]},
        {"id":3,"title":"Model - verdicts served /s (ALERT vs OK)","type":"timeseries","gridPos":{"h":8,"w":12,"x":0,"y":8},
         "datasource":{"type":"prometheus","uid":"prometheus-ds"},
         "targets":[{"refId":"A","expr":"sum(rate(fraud_verdicts_total[1m])) by (verdict)","legendFormat":"{{verdict}}"}]},
        {"id":4,"title":"Model - fraud-alert ratio","type":"stat","gridPos":{"h":8,"w":12,"x":12,"y":8},
         "datasource":{"type":"prometheus","uid":"prometheus-ds"},
         "targets":[{"refId":"A","expr":"sum(rate(fraud_verdicts_total{verdict=\"ALERT\"}[1m])) / clamp_min(sum(rate(fraud_verdicts_total[1m])), 0.0001)"}]}
      ]
    }
---
apiVersion: v1
kind: ConfigMap
metadata:
  name: grafana-alerting
data:
  alerts.yaml: |
    apiVersion: 1
    groups:
      - orgId: 1
        name: fraud
        folder: fraud
        interval: 30s
        rules:
          - uid: fraud-alert-rate
            title: Model fraud-alert rate abnormally high
            condition: C
            for: 0s
            data:
              - refId: A
                relativeTimeRange: {from: 120, to: 0}
                datasourceUid: prometheus-ds
                model: {refId: A, instant: true, expr: "sum(rate(fraud_verdicts_total{verdict=\"ALERT\"}[1m]))"}
              - refId: C
                datasourceUid: __expr__
                model:
                  refId: C
                  type: threshold
                  expression: A
                  conditions:
                    - evaluator: {type: gt, params: [0.5]}
            labels: {severity: page}
            annotations: {summary: "The model is flagging fraud far above its baseline - possible attack or drift"}
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: grafana
spec:
  replicas: 1
  selector: {matchLabels: {app: grafana}}
  template:
    metadata: {labels: {app: grafana}}
    spec:
      containers:
        - name: grafana
          image: grafana/grafana:11.1.0
          env:
            - {name: GF_SECURITY_ADMIN_PASSWORD, value: "admin"}
            - {name: GF_AUTH_ANONYMOUS_ENABLED, value: "true"}
            - {name: GF_AUTH_ANONYMOUS_ORG_ROLE, value: "Admin"}
          ports: [{containerPort: 3000}]
          volumeMounts:
            - {name: ds, mountPath: /etc/grafana/provisioning/datasources}
            - {name: dashprov, mountPath: /etc/grafana/provisioning/dashboards}
            - {name: dashjson, mountPath: /var/lib/grafana/dashboards}
            - {name: alerting, mountPath: /etc/grafana/provisioning/alerting}
      volumes:
        - {name: ds, configMap: {name: grafana-datasource}}
        - {name: dashprov, configMap: {name: grafana-dashboard-provider}}
        - {name: dashjson, configMap: {name: grafana-dashboard-json}}
        - {name: alerting, configMap: {name: grafana-alerting}}
---
apiVersion: v1
kind: Service
metadata:
  name: grafana
spec:
  selector: {app: grafana}
  ports: [{port: 3000, targetPort: 3000}]
EOF
kubectl apply -f k8s/grafana.yaml
kubectl rollout status deployment/grafana
kubectl port-forward service/grafana 3000:3000 &
```

```bash
# PREREQUISITE: data/sample.csv is block 5's committed sample (its step 6).
# Missing? rebuild it - make_sample.py reads data/creditcard.csv, from block 1.
ls -l data/sample.csv || python scripts/make_sample.py

# a real fraud row from the committed sample - it scores 1.0, verdict ALERT
FRAUD=$(python -c "import pandas as pd, json; d = pd.read_csv('data/sample.csv'); \
f = d[d.Class == 1].iloc[0]; \
print(json.dumps({'time': float(f.Time), 'amount': float(f.Amount), \
**{f'v{i}': float(f[f'V{i}']) for i in range(1, 29)}}))")

# single quotes: the loop must be evaluated INSIDE the pod, not by your shell.
# The payload travels as an env var - never inlined into the script.
kubectl run flood --image=curlimages/curl --restart=Never --env="FRAUD=$FRAUD" --command -- \
  sh -c 'end=$(($(date +%s)+120)); while [ $(date +%s) -lt $end ]; do \
    curl -s -o /dev/null -X POST http://fraud-api/predict \
      -H "Content-Type: application/json" -d "$FRAUD"; done' 

# watch the rule state climb: inactive -> pending -> firing (~50 s)
curl -s -u admin:admin \
  http://localhost:3000/api/prometheus/grafana/api/v1/rules \
  | grep -o '"state":"[a-z]*"'
```

**Ce que fait chaque commande**

- `provisioning/datasources` — La datasource Prometheus, décrite en YAML avec un `uid` fixe. Grafana la crée au démarrage — jamais à la main dans l'UI, sinon elle n'est pas dans Git.
- `fraud.json` — Étage infra : débit et latence p95, depuis l'instrumentator. Étage modèle : le taux de verdicts ALERT/OK et le ratio d'alertes, depuis `fraud_verdicts_total`. L'infra peut être verte pendant que le modèle déraille — d'où les deux étages.
- `alerts.yaml` — Elle évalue `sum(rate(fraud_verdicts_total{verdict="ALERT"}[1m]))` et passe en firing au-delà de 0,5 alerte/s. Provisionnée, donc versionnée : l'alerte fait partie du code, pas d'un réglage oublié dans l'UI.
- `ls -l data/sample.csv || python scripts/make_sample.py` — Le seul prérequis de cette étape qui vienne d'un autre bloc. `data/sample.csv` est fabriqué et commité au **bloc 5, étape 6** ; sans lui, la ligne suivante meurt sur `FileNotFoundError: [Errno 2] No such file or directory: 'data/sample.csv'` et le flood ne part jamais. On le régénère plutôt que d'en inventer un ici : le flood n'a de sens que si la ligne envoyée est une **vraie** fraude, celle qui sort un score de 1.0 et un verdict ALERT — une transaction bricolée à la main ferait grimper le mauvais compteur. `make_sample.py` relit `data/creditcard.csv`, téléchargé au bloc 1 : si lui aussi manque, reprenez l'étape 1 du bloc 1.
- `GF_AUTH_ANONYMOUS_ENABLED` — Accès anonyme en Admin — pratique pour un cluster de démo, à bannir en production. En vrai, on met un mot de passe et un SSO.

> Vous devriez voir : sur `http://localhost:3000`, le dashboard « Fraud detection — infra & model ». Les deux panneaux **infra** bougent tout de suite ; les deux panneaux **modèle** affichent « No data » tant que personne n'a appelé `/predict` — la série `fraud_verdicts_total` n'existe qu'au premier verdict. Ils s'allument au flood. Puis la règle passe de `inactive` à `firing` en une cinquantaine de secondes, avec le ratio d'alertes à 1. Coupez le flood (`kubectl delete pod flood`) : quelques minutes plus tard, l'alerte se referme.

<a id="lab-18"></a>

## 18. Le capteur de drift : scripts/check_drift.py

Le script compare la distribution des scores récents à une référence (test de Kolmogorov-Smirnov) et sort en code 1 si elle a bougé — exactement ce qu'un cron ou une CI sait transformer en alerte. On le teste avec une dérive fabriquée ; régénérez recent_scores avec beta(2, 20) pour voir le cas « OK ».

```bash
cd fraud-detection
source .venv/bin/activate
pip install scipy numpy
mkdir -p scripts data
cat > scripts/check_drift.py <<'EOF'
"""Compare recent prediction scores against a reference distribution (KS test)."""
import json
import sys
from pathlib import Path

import numpy as np
from scipy import stats

REFERENCE = Path("data/reference_scores.json")
RECENT = Path("data/recent_scores.json")
P_THRESHOLD = 0.05


def load_scores(path):
    if not path.exists():
        print(f"missing file: {path}")
        sys.exit(2)
    return np.array(json.loads(path.read_text()))


def main():
    ref = load_scores(REFERENCE)
    recent = load_scores(RECENT)
    ks_stat, p_value = stats.ks_2samp(ref, recent)
    print(f"reference: n={len(ref)}  mean={ref.mean():.3f}  q95={np.quantile(ref, 0.95):.3f}")
    print(f"recent:    n={len(recent)}  mean={recent.mean():.3f}  q95={np.quantile(recent, 0.95):.3f}")
    print(f"KS statistic={ks_stat:.3f}  p-value={p_value:.4f}")
    if p_value < P_THRESHOLD:
        print("ALERT: score distribution has drifted")
        return 1
    print("OK: no significant drift detected")
    return 0


if __name__ == "__main__":
    sys.exit(main())
EOF
python - <<'EOF'
import json
import numpy as np
rng = np.random.default_rng(0)
json.dump(rng.beta(2, 20, 1000).tolist(), open("data/reference_scores.json", "w"))
json.dump(rng.beta(4, 10, 500).tolist(), open("data/recent_scores.json", "w"))
EOF
python scripts/check_drift.py
echo "exit code: $?"
```

**Ce que fait chaque commande**

- `source .venv/bin/activate` — Cette étape est la dernière du jour 5 : le terminal a souvent été fermé entre-temps. Sans le venv, `pip install` écrit ailleurs (ou refuse d'écrire) et `python scripts/check_drift.py` ne trouve pas scipy.
- `pip install scipy numpy` — scipy fournit le test statistique, numpy les tableaux de nombres. Le script ne tourne pas sans les deux.
- `stats.ks_2samp(ref, recent)` — Le test de Kolmogorov-Smirnov à deux échantillons : il mesure l'écart entre deux distributions et renvoie une p-value.
- `p_value < 0.05` — La règle de décision : sous 5 %, l'écart est trop grand pour être un hasard — on parle de dérive. Le seuil est un choix, pas une loi.
- `rng.beta(2, 20) vs rng.beta(4, 10)` — Deux lois volontairement différentes : la référence est concentrée près de 0, la « récente » est décalée vers le haut. La dérive est fabriquée exprès.
- `sys.exit(main())` — Fait du code de retour de main() le code de sortie du processus : 1 = alerte. C'est ce que la CI ou le cron surveille — pas le texte affiché.
- `echo "exit code: $?"` — `$?` est le code de sortie de la dernière commande. La seule façon de le voir sans écrire un script autour.

> Vous devriez voir : les deux distributions résumées, le test KS, « ALERT: score distribution has drifted » et exit code: 1.

<a id="lab-19"></a>

## 19. Rollback niveau 1 : l'application

Suspect n° 1 : le code. Kubernetes garde l'historique des rollouts — la marche arrière est une commande, à répéter à froid pour qu'elle soit un réflexe le jour J.

```bash
kubectl rollout history deployment/fraud-api
kubectl rollout undo deployment/fraud-api
kubectl rollout status deployment/fraud-api
kubectl get deployment fraud-api -o wide
```

```bash
# the drill is over: roll forward, or the cluster stays on an image
# built before /metrics existed - and Prometheus goes DOWN
kubectl set image deployment/fraud-api fraud-api=fraud-api:0.3
kubectl rollout status deployment/fraud-api
```

**Ce que fait chaque commande**

- `kubectl rollout history deployment/fraud-api` — Liste les révisions gardées par Kubernetes. Chaque `set image` en a créé une : l'historique était là sans que vous le demandiez.
- `kubectl rollout undo` — Revient à la révision précédente. Par un rolling update, donc sans coupure — le rollback n'est pas plus brutal que le déploiement.
- `kubectl get deployment -o wide` — La preuve, pas la promesse : on relit la colonne IMAGES pour confirmer quelle version tourne après la marche arrière.

> Vous devriez voir : la colonne IMAGES revenue à fraud-api:0.2 — la version précédente, de retour en quelques secondes, sans coupure — puis remontée à 0.3 après la marche avant. Ne restez jamais sur 0.2 : elle a été bâtie **avant** l'étape 14, elle n'a pas de route `/metrics`, et la cible Prometheus passerait DOWN pour tout le reste du cours.

<a id="lab-20"></a>

## 20. Rollback niveau 2 : le modèle (alias MLflow)

Suspect n° 2 : le modèle. Le geste du bloc 4 : repointer l'alias `@production` du registry vers la version précédente — aucun rebuild, aucun manifest. Un `rollout restart` force les pods à recharger `models:/fraud-detector@production`. Et comme à l'étape 19, l'exercice se termine par la **marche avant** : on ne laisse pas le bloc 7 démarrer sur un modèle que personne n'a choisi.

```bash
# macOS: AirPlay Receiver holds port 5000, and MLflow then answers
# "MlflowException: API request ... failed with error code 403". Either free
# the port (block 3) or point this line at the port MLflow really listens on.
export MLFLOW_TRACKING_URI="${MLFLOW_TRACKING_URI:-http://localhost:5000}"
echo "talking to MLflow on $MLFLOW_TRACKING_URI"

python - <<'EOF'
import os
from mlflow import MlflowClient

client = MlflowClient(tracking_uri=os.environ.get(
    "MLFLOW_TRACKING_URI", "http://localhost:5000"))
current = client.get_model_version_by_alias("fraud-detector", "production")
print("in production before:", current.version)
if int(current.version) <= 1:
    print("version 1 is already in production: no earlier version to roll back to.")
    raise SystemExit(0)
previous = str(int(current.version) - 1)
client.set_registered_model_alias("fraud-detector", "production", previous)
after = client.get_model_version_by_alias("fraud-detector", "production")
print("in production after:", after.version)
EOF

# only restart if the alias actually moved - SystemExit stopped python, not the shell
kubectl rollout restart deployment/fraud-api
kubectl rollout status deployment/fraud-api

# the restart just killed step 7's tunnel ("lost connection to pod"): rebuild
# it, or the curl below returns NOTHING - empty output, exit code 52
pkill -f "port-forward" || true
kubectl port-forward service/fraud-api 8000:80 &
sleep 2

# the proof: the cluster must announce the SAME version as the registry
curl -s http://localhost:8000/health
```

```bash
# the drill is over: roll the alias FORWARD, exactly as step 19 rolled the
# image forward. Left as is, block 7 would open on the n-1 model, chosen by
# nobody - and nobody would know.
python - <<'EOF'
import os
from mlflow import MlflowClient

client = MlflowClient(tracking_uri=os.environ.get(
    "MLFLOW_TRACKING_URI", "http://localhost:5000"))
versions = client.search_model_versions("name='fraud-detector'")
latest = max(versions, key=lambda v: int(v.version))
client.set_registered_model_alias("fraud-detector", "production", latest.version)
back = client.get_model_version_by_alias("fraud-detector", "production")
print("back in production:", back.version)
EOF

kubectl rollout restart deployment/fraud-api
kubectl rollout status deployment/fraud-api

pkill -f "port-forward" || true
kubectl port-forward service/fraud-api 8000:80 &
sleep 2
curl -s http://localhost:8000/health
```

**Ce que fait chaque commande**

- `export MLFLOW_TRACKING_URI="${MLFLOW_TRACKING_URI:-…}"` — L'URI du registry devient réglable, au lieu d'être écrite en dur dans le script. La forme `${VAR:-défaut}` garde `http://localhost:5000` si vous n'avez rien exporté, et respecte votre valeur sinon. Utile sur macOS : le Récepteur AirPlay tient le port 5000 et intercepte l'appel, MLflow répond alors `MlflowException: API request … failed with error code 403` — un message qui ne dit nulle part le mot AirPlay. Même remède qu'au bloc 3 : couper le Récepteur AirPlay, ou déplacer MLflow sur un autre port et l'exporter ici.
- `client.get_model_version_by_alias("fraud-detector", "production")` — Demande au registry MLflow quelle version porte l'alias aujourd'hui. On lit avant d'écrire — c'est ce qui donne le n-1.
- `if int(current.version) <= 1` — Le garde-fou. Si l'alias est déjà sur la version 1, il n'y a pas de version d'avant : le script le dit et s'arrête proprement, au lieu de viser une version 0 qui n'existe pas.
- `client.set_registered_model_alias(…, previous)` — Repointe l'alias `@production` vers la version d'avant. Aucun rebuild, aucun manifest : le modèle servi change par un pointeur.
- `kubectl rollout restart deployment/fraud-api` — Redémarre les pods un par un, sans coupure et sans changer l'image. Nécessaire ici : le modèle est chargé au démarrage, il faut donc redémarrer pour le relire.
- `pkill -f "port-forward" ; kubectl port-forward … &` — Deux lignes sans lesquelles le contrôle de cette étape ne contrôle rien. Le `rollout restart` qui précède remplace les pods : le tunnel de l'étape 7 perd celui auquel il était attaché et meurt — son log affiche `error: lost connection to pod`, alors que le process `kubectl`, lui, reste bien vivant dans la liste des jobs. Le `curl` suivant ne renvoie alors **rien du tout** : sortie vide, code de retour 52. On reconstruit donc le tunnel **avant** de mesurer, comme à l'étape 15.
- `curl -s … /health` — Le seul critère observable de cette étape. « in production after » prouve que le **registre** a bougé, pas que le **cluster** l'a suivi : seul `model_version` dans `/health` le dit. S'il répond `local-joblib`, les pods n'ont jamais joint MLflow et le rollback modèle est resté sans effet. Et s'il ne renvoie rien du tout, ce n'est pas le cluster : c'est le tunnel, reconstruit deux lignes plus haut.
- `max(versions, key=…) puis set_registered_model_alias` — La marche avant, symétrique du `set image … 0.3` de l'étape 19. On cherche la version la plus haute du modèle enregistré et on y ramène `@production` : l'exercice de rollback ne doit pas laisser le registre sur n-1. Sans ces lignes, le bloc 6 se termine sur l'ancien modèle et le bloc 7 démarre en le servant, sans que personne ne l'ait décidé — le pire des états, parce qu'il est invisible.
- `rollout undo vs @production` — Rollback applicatif (étape 19) et rollback modèle (ici) sont indépendants. Savoir lequel jouer, c'est avoir identifié le vrai coupable.

> Vous devriez voir, en deux temps. **Retour arrière** : « in production after » = la version n-1, les pods redémarrer un à un, et surtout `curl -s http://localhost:8000/health` renvoyer ce **même** numéro dans `model_version`. **Marche avant** : « back in production » = la version la plus haute, et le second `/health` qui l'annonce à son tour. C'est sur ce dernier chiffre que le bloc se termine — le bloc 7 doit ouvrir sur le modèle courant. Sortie vide au lieu du JSON : le tunnel est mort, rejouez les deux lignes `pkill` / `port-forward`. `"local-joblib"` à la place du numéro : vos pods n'ont jamais atteint MLflow, ils servent le modèle figé dans l'image et repointer l'alias n'a rien changé — voyez la boîte « Si ça coince ».

<a id="lab-21"></a>

## 21. Le post-mortem : une page, écrite à froid

L'incident est clos, mais rien n'est appris tant que rien n'est écrit. Un post-mortem tient en une page et se range dans le dépôt, à côté du code : incident, détection, diagnostic, remède, ce qu'on change. On ne cherche pas un coupable — on cherche ce qui a permis à l'erreur de passer.

```bash
mkdir -p docs
cat > docs/postmortem.md <<'EOF'
# Post-mortem - fraud-api v0.3

## Incident
What, when, for how long, and who was affected by it.

## Detection
How we found out: an alert, a metric, drift, or a human looking?
How long between the start and the detection?

## Diagnosis
What we believed, what we checked, what turned out to be true.
Culprit: the code (image) or the model (@production alias)?

## Fix
The move actually played: kubectl rollout undo and/or the alias repointed.
How long between detection and back to normal?

## What we change
Two or three concrete actions, each with an owner.
Not "be more careful": a probe, a test, a threshold.
EOF

# now OPEN the file and replace each question by your own answer,
# then - and only then - commit it
git add docs/postmortem.md
git commit -m "docs: post-mortem of the v0.3 incident"
```

**Ce que fait chaque commande**

- `docs/postmortem.md` — Dans le dépôt, pas dans un outil tiers. Le post-mortem vit avec le code qu'il raconte, et se relit au prochain incident.
- `## Detection` — La section la plus utile. Un incident vu par un client et non par une métrique désigne le trou du monitoring — c'est là que le bloc s'améliore.
- `## What we change` — Des actions vérifiables, avec un responsable. Sans elles, le post-mortem est un récit ; avec elles, c'est un correctif.
- `git commit` — Le post-mortem est un livrable comme un autre : versionné, daté, relisible. Un fichier non commité disparaît en une semaine.

> Vous devriez voir : `docs/postmortem.md` commité dans le dépôt, ses cinq sections remplies avec votre propre incident — celui des étapes 19 et 20.

---

# Block 6 · the walkthrough, step by step

> **Generated file**, from the site's `bloc-7.html`, which remains the source of truth for the lab. Do not edit by hand: it is rewritten in full on every run.

The 21 steps of the Kubernetes block, command by command. Each "At the keyboard" hinge in the deck opens straight onto its step.

<a id="lab-1-en"></a>

## 1. Install kind and kubectl

kind ("Kubernetes in Docker") runs a real cluster inside Docker containers — perfect for learning without a cloud bill. kubectl is the universal remote for any Kubernetes cluster.

```bash
# macOS
brew install kind kubectl

# Linux
curl -Lo ./kind https://kind.sigs.k8s.io/dl/v0.23.0/kind-linux-amd64
chmod +x ./kind
sudo mv ./kind /usr/local/bin/kind
curl -LO https://dl.k8s.io/release/v1.30.0/bin/linux/amd64/kubectl
chmod +x kubectl
sudo mv kubectl /usr/local/bin/kubectl

kind version
kubectl version --client
```

**What each command does**

- `brew install kind kubectl` — On macOS, Homebrew installs both binaries in one go. On Linux we download them by hand — same tools, more steps.
- `curl -Lo ./kind <url>` — Downloads the file. `-L` follows redirects (without it you get a "moved" page, not the binary), `-o` picks the local name.
- `curl -LO <url>` — Same thing, but `-O` (the letter O) keeps the remote file name instead of inventing one.
- `chmod +x ./kind` — Makes the file executable. A downloaded binary arrives without that permission: skip `chmod` and you get "Permission denied".
- `sudo mv ./kind /usr/local/bin/kind` — Moves the binary into a folder on the PATH so you can call it from anywhere. `sudo` because that folder is system-owned.
- `kubectl version --client` — `--client` prints only the local binary's version without trying to reach a cluster — handy when there isn't one yet.

> You should see: kind v0.23.x (or newer) and kubectl's client version, with no error.

<a id="lab-2-en"></a>

## 2. Create the local cluster

One single command creates a complete Kubernetes node inside a container and configures kubectl to talk to it.

```bash
kind create cluster --name mlops
kubectl get nodes
```

**What each command does**

- `kind create cluster` — Starts a Docker container holding a complete Kubernetes (API server, scheduler, kubelet) and writes the access config into your ~/.kube/config.
- `--name mlops` — Names the cluster. The kubectl context will be called `kind-mlops` — and every later `kind` command will ask for that name.
- `kubectl get nodes` — Lists the cluster's machines. Here just one: the control-plane node, which also runs your pods.

> You should see: one mlops-control-plane node with STATUS Ready (allow 60 to 90 seconds on the first run).

<a id="lab-3-en"></a>

## 3. Rebuild the image with block 4's app

The fraud-api:0.1 image built in block 3 shipped the .pkl app, which ignores MLFLOW_TRACKING_URI. Rebuild it with block 4's app (registry + fallback) and the requirements.txt that contains mlflow — that is the image the cluster will load.

```bash
cd fraud-detection
source .venv/bin/activate
docker build -t fraud-api:0.1 .
```

**What each command does**

- `source .venv/bin/activate` — Activates the repo's venv in this terminal. On the reference Linux VM, plain `python` does not exist and `pip install` outside a venv hits `externally-managed-environment`: the whole block types `python` and `pip` afterwards, so activate it on the very first command — and in every new terminal.
- `docker build -t fraud-api:0.1 .` — Rebuilds the image from the Dockerfile. Reusing the same tag overwrites block 3's old image — that is intentional.
- `-t fraud-api:0.1` — Gives the image a name and a version. Without `-t` it only has an unreadable ID and the manifests can't refer to it.
- `.` — The dot is not decoration: it is the build context, the folder handed to Docker. Here the current directory, `fraud-detection`.

> You should see: the build finish on "naming to docker.io/library/fraud-api:0.1", and docker images fraud-api show a brand-new CREATED.

<a id="lab-4-en"></a>

## 4. Load the local image into the cluster

The kind cluster cannot see your local Docker images: you must load them into its nodes explicitly. Forgetting this is THE number 1 cause of the infamous ImagePullBackOff.

```bash
docker images fraud-api
kind load docker-image fraud-api:0.1 --name mlops
```

**What each command does**

- `docker images fraud-api` — Lists your local Docker images named fraud-api. A check before loading.
- `kind load docker-image fraud-api:0.1` — Copies the image from your Docker into the kind node. The cluster is a separate world: it can't see your images until you push them in.
- `--name mlops` — Says which cluster to load into. With several clusters and no flag, the image lands elsewhere — and the pod stays in ImagePullBackOff.

> You should see: the fraud-api:0.1 image listed by docker images, then the line "Image: "fraud-api:0.1" … loaded" with no error.

<a id="lab-5-en"></a>

## 5. k8s/configmap.yaml — config outside the image

The MLflow URL does not live in the image: it lives in a ConfigMap. What remains is **which** address to write in it — and that is where everyone gets it wrong. From a pod, `localhost` means the pod itself. And `host.docker.internal` does not resolve either: that name is known to Docker Desktop, not to the cluster's DNS, and a kind pod never sees it — macOS included. The only address that works is the **`kind` network's gateway IP** (typically 172.18.0.1): the command below computes and injects it, rather than making you retype it. Keep block 4's MLflow server running with `--host 0.0.0.0` — bound to 127.0.0.1 only, it will ignore the gateway. And on macOS, turn off AirPlay Receiver: it holds port 5000 (block 3). **Then check the pods really reach it**: from step 7 on, `model_source` in `/health` must say `registry`. If it says `local`, resolution failed and the fallback swallowed the error silently.

```bash
mkdir -p k8s

# the address of the host, SEEN FROM A POD. Not localhost (that is the pod),
# not host.docker.internal (unknown to the cluster DNS, macOS included):
# the gateway of the docker network kind runs on.
GW=$(docker network inspect kind -f '{{(index .IPAM.Config 0).Gateway}}')
echo "kind gateway: $GW"        # typically 172.18.0.1

# unquoted EOF here, on purpose: $GW must be expanded NOW, into the file
cat > k8s/configmap.yaml <<EOF
apiVersion: v1
kind: ConfigMap
metadata:
  name: fraud-api-config
data:
  MLFLOW_TRACKING_URI: "http://${GW}:5000"
EOF
cat k8s/configmap.yaml           # read it back: an IP, not a name
kubectl apply -f k8s/configmap.yaml
```

**What each command does**

- `mkdir -p k8s` — Creates the folder. `-p` doesn't complain if it already exists and creates missing parents along the way.
- `docker network inspect kind -f '…Gateway'` — Your machine's address **as seen from a pod**. kind runs the cluster in containers attached to a Docker network called `kind`; that network's gateway is the only entry point to the host that is routable from a pod. `localhost` there means the pod, and `host.docker.internal` does not resolve — it is a Docker Desktop name the cluster's DNS knows nothing about.
- `cat > fichier <<EOF … EOF` — Writes everything that follows into the file until the EOF marker. Here the marker carries **no quotes**, unlike the other steps: the shell must replace `${GW}` with the computed IP before writing. With `'EOF'`, the ConfigMap would hold the literal string `${GW}` and the pods would look for a host by that name.
- `kubectl apply -f k8s/configmap.yaml` — Sends the file to the cluster: creates the object if absent, updates it otherwise. The basic declarative command.
- `kind: ConfigMap` — A plain configuration keyring. It holds what differs between environments, so you never rebuild the image just because a URL moved.

> You should see: `kind gateway: 172.18.0.1` (or another 172.x address), then the YAML read back with `MLFLOW_TRACKING_URI: "http://172.18.0.1:5000"` — **an IP, not a name** — and finally configmap/fraud-api-config created (or configured if you replay the step). If `GW` comes back empty, the `kind` network does not exist: step 2's cluster is not running.

<a id="lab-6-en"></a>

## 6. k8s/deployment.yaml — 3 replicas and the three probes

The full contract: 3 replicas, bounded resources, and the three probes. The startupProbe is generous (60 × 2 s = 120 s of grace) because the model is slow to load — without it, liveness kills the pod before loading finishes, in a loop. Keep block 4's MLflow server on: pods load the model at startup.

```bash
cat > k8s/deployment.yaml <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: fraud-api
  labels:
    app: fraud-api
spec:
  replicas: 3
  selector:
    matchLabels:
      app: fraud-api
      track: stable
  template:
    metadata:
      labels:
        app: fraud-api
        track: stable
    spec:
      terminationGracePeriodSeconds: 30
      containers:
        - name: fraud-api
          image: fraud-api:0.1
          imagePullPolicy: Never
          ports:
            - containerPort: 8000
          env:
            - name: MLFLOW_TRACKING_URI
              valueFrom:
                configMapKeyRef:
                  name: fraud-api-config
                  key: MLFLOW_TRACKING_URI
          resources:
            requests:
              cpu: 250m
              memory: 512Mi
            limits:
              cpu: 500m
              memory: 1Gi
          lifecycle:
            preStop:
              exec:
                command: ["sh", "-c", "sleep 5"]   # drain before SIGTERM
          startupProbe:
            httpGet:
              path: /health
              port: 8000
            failureThreshold: 60
            periodSeconds: 2
          readinessProbe:
            httpGet:
              path: /health
              port: 8000
            periodSeconds: 5
            failureThreshold: 3
          livenessProbe:
            httpGet:
              path: /health
              port: 8000
            periodSeconds: 10
            failureThreshold: 3
EOF
kubectl apply -f k8s/deployment.yaml
```

**What each command does**

- `replicas: 3` — The desired state: three copies of the pod at all times. Kubernetes will hold that on its own, whatever happens.
- `imagePullPolicy: Never` — Forbids fetching the image from Docker Hub. Required here: the image only exists inside the node, put there by `kind load`.
- `requests / limits` — `requests` = what is reserved to schedule the pod (250m = a quarter of a core). `limits` = the ceiling: past it CPU gets throttled and memory kills the container.
- `preStop: sleep 5` — The three lines that make "no downtime" true. On shutdown, Kubernetes removes the pod from the endpoints **and** sends SIGTERM in parallel: with no delay, in-flight connections drop. The `sleep 5` lets the Service update before the process stops. Measured on this cluster: **224 requests lost without, 0 with**, at identical load.
- `startupProbe` — Gives a slow startup the time to finish: 60 tries × 2 s = 120 s of grace — enough to cover the 30-90 s this block itself announces for loading a model. Until it succeeds, the other two probes are on hold.
- `readinessProbe` — "Can I take traffic?" If it fails, the pod is pulled from the Service but stays alive. It is **necessary** for a seamless rolling update — but not sufficient: measured on this cluster, a rollout under traffic without `preStop` drops **224 requests out of 33,583** (0.67%). The pod stops accepting connections before it has left the Service endpoints.
- `livenessProbe` — "Am I still alive?" If it fails, the pod is killed and recreated. Pair it with the startupProbe or it kills during model loading — in a loop.
- `configMapKeyRef` — Injects one ConfigMap key as a container environment variable. Config gets into the pod without ever getting into the image.

> You should see: deployment.apps/fraud-api created.

<a id="lab-7-en"></a>

## 7. k8s/service.yaml — the switchboard, then the first call

The Service selects `app: fraud-api` without looking at `track` — that detail will matter for the canary. Watch the pods start, then call the API served by the cluster.

```bash
cat > k8s/service.yaml <<'EOF'
apiVersion: v1
kind: Service
metadata:
  name: fraud-api
spec:
  type: ClusterIP
  selector:
    app: fraud-api
  ports:
    - port: 80
      targetPort: 8000
EOF
kubectl apply -f k8s/service.yaml
kubectl get pods -w
# Ctrl-C once the 3 pods are Running and READY 1/1, then FREE PORT 8000:
# block 3's compose still holds it, and a port-forward that fails in the
# background fails SILENTLY - the curl below would answer 200 from block 3.
pkill -f "port-forward" || true
docker compose down 2>/dev/null || true
kubectl port-forward service/fraud-api 8000:80 &
sleep 2
curl -s http://localhost:8000/health
```

**What each command does**

- `type: ClusterIP` — A stable address internal to the cluster: pods come and go, the name `fraud-api` stays. Not reachable from outside — hence the port-forward.
- `port: 80 / targetPort: 8000` — You call the Service on 80, it forwards to the container's port 8000. Two different numbers, two different roles.
- `kubectl get pods -w` — `-w` for "watch": the command doesn't return and prints every state change live. Ctrl-C to leave.
- `pkill -f "port-forward"` — Kills tunnels left open by an earlier session. Two `port-forward`s on the same port do not coexist: the second one fails, and since it is launched with `&`, it fails **without a word**. The `|| true` keeps the command from erroring out when there was nothing to kill.
- `docker compose down` — The real culprit on port 8000: block 3's `docker compose up`, which nothing ever stopped. It publishes 8000 and answers 200 — with block 3's API and its **old model**. Without this line, the curl below validates a container that has nothing to do with the cluster.
- `kubectl port-forward service/fraud-api 8000:80 &` — Opens a tunnel from your localhost:8000 to the Service's port 80. The trailing `&` pushes it into the background so you get your terminal back.
- `curl -s http://localhost:8000/health` — `-s` for "silent": hides the progress bar and leaves only the JSON response.

> You should see: the 3 pods go from ContainerCreating to Running 1/1, then the /health JSON with `"status":"ok"` **and `"model_source":"registry"`** — served from the cluster, with the registry's model. If `model_source` says `local`, the pods are not reaching MLflow: go back to step 5's gateway IP, or step 20's model rollback will be played for nothing.

<a id="lab-8-en"></a>

## 8. Self-healing, with your own eyes

Kill a pod: the Deployment notices the gap with the desired state (3 replicas) and recreates one, without asking your permission. The declarative idea, in action.

```bash
kubectl get pods
kubectl delete pod $(kubectl get pods -l app=fraud-api -o jsonpath='{.items[0].metadata.name}')
kubectl get pods
```

**What each command does**

- `kubectl delete pod <nom>` — Deletes the pod for real. The Deployment then sees only 2 of 3 remain and starts a replacement at once.
- `-l app=fraud-api` — Filters by label. This is Kubernetes' language: you don't name objects, you select them by tag.
- `-o jsonpath='{.items[0].metadata.name}'` — Extracts the first pod's name from the list, raw. The surrounding `$(...)` feeds that name straight into the delete command.

> You should see: the deleted pod vanishes and a replacement with an AGE of a few seconds appears — still 3 replicas.

<a id="lab-9-en"></a>

## 9. The canary: 1 replica of v0.2 next to 3 stable ones

Build v0.2 (the content can be identical — the mechanism is what we observe), load it into kind, then deploy it as a canary: same `app=fraud-api` labels, but `track=canary`. The Service routes to all 4 pods → the canary receives ~25% of the traffic.

```bash
docker build -t fraud-api:0.2 .
kind load docker-image fraud-api:0.2 --name mlops
cat > k8s/deployment-canary.yaml <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: fraud-api-canary
  labels:
    app: fraud-api
spec:
  replicas: 1
  selector:
    matchLabels:
      app: fraud-api
      track: canary
  template:
    metadata:
      labels:
        app: fraud-api
        track: canary
    spec:
      terminationGracePeriodSeconds: 30
      containers:
        - name: fraud-api
          image: fraud-api:0.2
          imagePullPolicy: Never
          ports:
            - containerPort: 8000
          env:
            - name: MLFLOW_TRACKING_URI
              valueFrom:
                configMapKeyRef:
                  name: fraud-api-config
                  key: MLFLOW_TRACKING_URI
          resources:
            requests:
              cpu: 250m
              memory: 512Mi
            limits:
              cpu: 500m
              memory: 1Gi
          lifecycle:
            preStop:
              exec:
                command: ["sh", "-c", "sleep 5"]   # drain before SIGTERM
          startupProbe:
            httpGet:
              path: /health
              port: 8000
            failureThreshold: 60
            periodSeconds: 2
          readinessProbe:
            httpGet:
              path: /health
              port: 8000
            periodSeconds: 5
            failureThreshold: 3
          livenessProbe:
            httpGet:
              path: /health
              port: 8000
            periodSeconds: 10
            failureThreshold: 3
EOF
kubectl apply -f k8s/deployment-canary.yaml
kubectl get pods -l app=fraud-api
```

**What each command does**

- `docker build -t fraud-api:0.2 .` — New version, new tag. The content may be identical: what we watch is the switching mechanism, not the code.
- `kind load docker-image fraud-api:0.2` — Every new image must be loaded into the cluster again. The reflex to build: build, then load — never one without the other.
- `labels app: fraud-api + track: canary` — The pod carries both tags. The Service only looks at `app`: it therefore picks it up alongside the stable ones, with no change to the Service.
- `selector.matchLabels track: canary` — The canary Deployment, on the other hand, only manages its own pods. Without `track`, the two Deployments would fight over the same pods.
- `replicas: 1` — One canary against three stable: one pod out of four, i.e. roughly 25% of traffic. This number is the risk dial.
- `replicas: 1 → ~25 %` — In real production the right starting dose is 5 % — that is what the course teaches. Here the granularity comes from the pod count: with 4 pods, one pod is worth 25 %, and going down to 5 % would take 20 replicas, out of reach for a local kind cluster. So we stay at ~25 %: the mechanism is identical, only the dose changes.

> You should see: 4 Running pods — 3 fraud-api (v0.1) and 1 fraud-api-canary (v0.2).

<a id="lab-10-en"></a>

## 10. Watch the traffic split

Send 40 requests from inside the cluster (we target /docs, which the probes never hit, for a clean count), then count what reached the canary in its logs.

```bash
kubectl run traffic --rm -it --restart=Never --image=busybox -- /bin/sh -c 'for i in $(seq 1 40); do wget -q -O /dev/null http://fraud-api/docs; done; echo done'
kubectl logs deployment/fraud-api-canary | grep -c 'GET /docs'
```

**What each command does**

- `kubectl run traffic --image=busybox` — Starts a throwaway pod inside the cluster. Necessary: the ClusterIP Service doesn't exist from your machine, only from within.
- `--rm -it` — `--rm` deletes the pod as soon as the command ends, `-it` attaches your terminal so you see the output live.
- `--restart=Never` — Creates a plain Pod, not a Job that would restart the loop. Without this flag your traffic test would run forever.
- `-- /bin/sh -c '…'` — The double dash separates kubectl's own options from the command to run inside the container. Everything after belongs to busybox.
- `grep -c 'GET /docs'` — `-c` counts matching lines instead of printing them. The result is the number of requests that landed on the canary.

> You should see: "done", then a count around 10 — 1 pod out of 4, i.e. ~25% of real traffic on the new version.

<a id="lab-11-en"></a>

## 11. Promote (rolling update) — or withdraw

Metrics hold? Promotion: the stable Deployment moves to v0.2 through a rolling update — one pod replaced at a time, never below strength — then the canary is withdrawn. Had it gone wrong: `kubectl delete -f k8s/deployment-canary.yaml` alone, and you are instantly back to 100% v0.1.

```bash
kubectl set image deployment/fraud-api fraud-api=fraud-api:0.2
kubectl rollout status deployment/fraud-api
kubectl delete -f k8s/deployment-canary.yaml
kubectl get deployment fraud-api -o wide
```

**What each command does**

- `kubectl set image deployment/fraud-api fraud-api=fraud-api:0.2` — Changes the image in place. The syntax is `container_name=image` — both are called fraud-api here, hence the repetition.
- `kubectl rollout status` — Blocks the terminal until the rollout finishes and exits non-zero if it fails. This is the one to put in a CI pipeline.
- `kubectl delete -f k8s/deployment-canary.yaml` — Deletes exactly what the file describes. On its own, this command is also your rollback: back to 100% stable.
- `-o wide` — Adds columns to the output, IMAGES among them — the fastest way to check which version is actually running.

> You should see: "deployment "fraud-api" successfully rolled out", the canary deleted, and the IMAGES column showing fraud-api:0.2.

<a id="lab-12-en"></a>

## 12. Install metrics-server (HPA prerequisite)

The HPA needs CPU measurements. On kind, metrics-server rejects the kubelets' certificates — the `--kubelet-insecure-tls` patch is the standard tweak for a local cluster.

```bash
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml
kubectl patch -n kube-system deployment metrics-server --type=json \
  -p '[{"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--kubelet-insecure-tls"}]'
kubectl -n kube-system rollout status deployment/metrics-server
kubectl top nodes
```

**What each command does**

- `kubectl apply -f https://…/components.yaml` — `-f` takes a URL just as well as a local file. Kubernetes downloads the manifest and applies it.
- `kubectl patch --type=json` — Edits an already deployed object without rewriting its whole YAML. The trailing `-` in `path` means "append to this list".
- `--kubelet-insecure-tls` — Tells metrics-server to accept kind's self-signed kubelet certificates. A lab setting — never in production.
- `kubectl top nodes` — Shows real CPU / memory usage. Only works if metrics-server is up: it is the proof the HPA will get its numbers.

> You should see: the node's CPU / MEMORY table. If "Metrics API not available", wait 30 s and rerun kubectl top nodes.

<a id="lab-13-en"></a>

## 13. The HPA, watched scaling up and down

Declare the elastic (3 to 6 replicas, 60% CPU target), generate load, and watch. If TARGETS will not take off, start a second load pod (load2). Scaling down takes ~5 minutes: the HPA is cautious by design.

```bash
kubectl autoscale deployment fraud-api --cpu-percent=60 --min=3 --max=6
kubectl run load --image=busybox -- /bin/sh -c "while true; do wget -qO- http://fraud-api/health; done"
kubectl get hpa fraud-api -w
# Ctrl-C once REPLICAS goes above 3 - but LEAVE the load running:
# step 15 needs it to perform a rolling update under real traffic.

# TARGETS still under 60% after two minutes? Ctrl-C, add a second
# generator, and watch again. Both stay up until step 15.
kubectl run load2 --image=busybox -- /bin/sh -c "while true; do wget -qO- http://fraud-api/health; done"
kubectl get hpa fraud-api -w
```

**What each command does**

- `kubectl autoscale deployment fraud-api` — Creates an HPA, the object that adjusts the replica count on its own. A shortcut for a manifest we don't need to write here.
- `--cpu-percent=60` — The target: 60% not of a whole core, but of the pod's `request` (250m) — i.e. 150m. That's the classic misreading.
- `--min=3 --max=6` — The elastic's bounds. The max protects your cluster: without it, a load loop could fill it completely.
- `kubectl run load --image=busybox -- sh -c "while true; do …"` — A pod hammering /health in an infinite loop to push CPU up. No `--rm` here: you must delete it by hand.
- `kubectl run load2 …` — A second generator, identical to the first. One busybox pod is not always enough to push three replicas past 150 milli-cores: on a fast machine, TARGETS tops out at 20-30% and the HPA never moves. Two pods double the pressure — and they are named `load` and `load2`, the two names step 15's cleanup deletes.
- `LEAVE the load running` — We do not cut it: the generator stays on until step 15, which will perform a rolling update **under real traffic** — that is the rolling update's promise, and the only way to measure whether the update truly drops requests. Bonus: the HPA scale-down (~5 min of calm before shrinking) can be watched while you move on.

> You should see: TARGETS climb above 60% and REPLICAS go from 3 to 4-6; once the load is deleted, back to 3 after a few minutes.

<a id="lab-14-en"></a>

## 14. Expose /metrics: infra metrics, then model metrics

Two levels of measurement. The instrumentator publishes `/metrics` with the **infra** metrics — throughput, latency, HTTP codes — without touching your routes. Then we add a **business** counter: how many ALERT verdicts against OK. That is the difference between watching the server and watching the **model**.

```bash
cd fraud-detection
source .venv/bin/activate

# requirements.txt: add these lines - pinned like the rest
prometheus-fastapi-instrumentator==7.0.0
prometheus-client==0.21.1

# src/serve/app.py: infra metrics, right after "app = FastAPI(...)"
from prometheus_fastapi_instrumentator import Instrumentator

Instrumentator().instrument(app).expose(app)

# src/serve/app.py: a business metric - count verdicts by type
from prometheus_client import Counter

VERDICTS = Counter("fraud_verdicts_total", "Model verdicts served", ["verdict"])

# in as_verdict(), increment before returning:
#     verdict = "ALERT" if s >= THRESHOLD else "OK"
#     VERDICTS.labels(verdict=verdict).inc()
#     return {"fraud_score": round(float(s), 4), "verdict": verdict}

pip install -r requirements.txt
python -c "from src.serve.app import app"
```

**What each command does**

- `source .venv/bin/activate` — The `pip install` and `python -c` below target the repo's venv, not the system Python. New terminal, new day: retype the line. Without it, on Ubuntu 24.04, pip answers `externally-managed-environment` and nothing installs.
- `python -c "from src.serve.app import app"` — The only observable check at this step: if the import passes silently, both libraries are there and the app starts. The cluster still runs image 0.2 — `/metrics` will only exist after step 15's build.
- `prometheus-fastapi-instrumentator` — The library that does the infra work. It must be in requirements.txt, otherwise the rebuilt image will crash on import.
- `Instrumentator().instrument(app)` — Hooks a middleware onto the app: every request is now timed and counted, without touching your routes.
- `Counter("fraud_verdicts_total", …, ["verdict"])` — The business counter: one series per `verdict` value. The instrumentator sees only HTTP — a 200 OK does not say whether the model flagged fraud. This counter does. It shows up on the same `/metrics`.
- `.expose(app)` — Adds the `/metrics` route that publishes the counters in the text format Prometheus reads. Without it, you measure but show nothing.

> You should see: `pip install` pulling both packages, then `python -c "from src.serve.app import app"` printing nothing at all — the import passes, the instrumentation is in place. That is **all** that is observable here: `/metrics` will only answer once the cluster runs the rebuilt image, at step 15.

<a id="lab-15-en"></a>

## 15. Rebuild (v0.3), deploy, check /metrics

The circuit becomes a reflex: build, kind load, set image, rollout. Step 7's port-forward drops during the rolling update — that is normal: replay `pkill -f "port-forward"` then `kubectl port-forward service/fraud-api 8000:80 &` before the curls, or the dead tunnel will make them fail silently.

```bash
docker build -t fraud-api:0.3 .
kind load docker-image fraud-api:0.3 --name mlops

# the load from step 13 is still hammering the API: this rollout happens
# UNDER TRAFFIC. A prober counts what gets served and what gets dropped.
kubectl run prober --image=curlimages/curl --restart=Never --command -- \
  sh -c 'ok=0; ko=0; end=$(($(date +%s)+120)); while [ $(date +%s) -lt $end ]; do
    if curl -s -f -m 2 -o /dev/null http://fraud-api/health; then ok=$((ok+1));
    else ko=$((ko+1)); fi; done; echo "ok=$ok ko=$ko"' &

kubectl set image deployment/fraud-api fraud-api=fraud-api:0.3
kubectl rollout status deployment/fraud-api

kubectl wait --for=condition=Ready=false pod/prober --timeout=180s 2>/dev/null
kubectl logs prober            # ok=... ko=0  -> not a single request lost

# the rollout killed the tunnel: rebuild it, or the curls below hit nothing
pkill -f "port-forward" || true
kubectl port-forward service/fraud-api 8000:80 &
sleep 2
curl -s http://localhost:8000/metrics | grep -c '^http_'

# the model storey stays empty until a verdict exists: ask for one, then look
curl -s -X POST http://localhost:8000/predict \
  -H "Content-Type: application/json" \
  -d '{"time": 3600, "amount": 129.90, "v14": -8.31, "v12": -5.20}'
curl -s http://localhost:8000/metrics | grep '^fraud_verdicts_total'

# now you can stop the load generators and the prober
kubectl delete pod load load2 prober --now --ignore-not-found
```

```bash
# and commit it: the CI image must carry /metrics too, or block 7 fails
git add src/serve/app.py requirements.txt k8s/
git commit -m "feat: expose Prometheus metrics, add k8s manifests"
git push
```

**What each command does**

- `docker build → kind load → set image → rollout status` — The four beats of every update here. Skip one and you deploy an image the cluster doesn't have, or believe an image is live when it isn't.
- `git push` — The move everyone forgets: so far block 6 has only written to your disk. Without this push, block 5's CI keeps building the GHCR image from end-of-block-6 code — **with no /metrics** — and block 7's joint 5 will fail on an image that never had the route.
- `grep -c '^http_'` — Counts the HTTP metrics instead of printing the first twenty lines: `/metrics` starts with Python's own counters (gc, process), and a `head -20` would show no `http_` line at all. Counting is checkable.
- `kubectl set image … fraud-api:0.3` — The new tag alone triggers a rolling update: Kubernetes sees the described pod is no longer the running one.
- `curl -X POST … /predict` — The business counter only exists from the **first verdict** on: a Prometheus series is born when it is incremented, not when it is declared. Without this prediction, `grep '^fraud_verdicts_total'` returns nothing — and you would think step 14 had failed.
- `delete pod load load2 prober --ignore-not-found` — The three throwaway pods from steps 13 and 15, deleted in one go. `load2` only exists if the HPA needed a second generator: `--ignore-not-found` avoids the error otherwise, and `--now` spares a busybox its thirty seconds of grace.

> You should see: `kubectl logs prober` printing `ko=0` — **not a single request lost** while pods were replaced under traffic. The `preStop` is what buys that: without it, the same measurement gives 224 drops. Then a non-zero count of `http_*` metrics. The Prometheus format starts with Python's own counters (gc, process) — hence the `grep` rather than a `head`, which would show only those. And finally, after the POST to `/predict`, the line `fraud_verdicts_total{verdict="OK"} 1.0` (or `"ALERT"`): **the first brick of the model storey**, the one step 17's dashboard is waiting for.

<a id="lab-16-en"></a>

## 16. Prometheus, from a minimal manifest

Three objects in one file: the scrape ConfigMap (every 15 s against the fraud-api Service), the Deployment, the Service. No Helm, no magic — just readable YAML.

```bash
cat > k8s/prometheus.yaml <<'EOF'
apiVersion: v1
kind: ConfigMap
metadata:
  name: prometheus-config
data:
  prometheus.yml: |
    global:
      scrape_interval: 15s
    scrape_configs:
      - job_name: fraud-api
        metrics_path: /metrics
        static_configs:
          - targets: ["fraud-api:80"]
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: prometheus
spec:
  replicas: 1
  selector:
    matchLabels:
      app: prometheus
  template:
    metadata:
      labels:
        app: prometheus
    spec:
      containers:
        - name: prometheus
          image: prom/prometheus:v2.53.0
          args:
            - --config.file=/etc/prometheus/prometheus.yml
          ports:
            - containerPort: 9090
          volumeMounts:
            - name: config
              mountPath: /etc/prometheus
      volumes:
        - name: config
          configMap:
            name: prometheus-config
---
apiVersion: v1
kind: Service
metadata:
  name: prometheus
spec:
  type: ClusterIP
  selector:
    app: prometheus
  ports:
    - port: 9090
      targetPort: 9090
EOF
kubectl apply -f k8s/prometheus.yaml
kubectl rollout status deployment/prometheus
kubectl port-forward service/prometheus 9090:9090 &
```

**What each command does**

- `scrape_interval: 15s` — Prometheus doesn't wait for metrics: it goes and fetches them every 15 seconds. That's the "pull" model, the opposite of shipping logs.
- `targets: ["fraud-api:80"]` — We target the Service — **a simplification, not the good practice**. Each scrape lands on one pod picked at random among the three: a single series mixes counters that have no reason to match, and Prometheus reads every dip as a counter reset. In production you scrape **per pod** (headless Service, `kubernetes_sd_configs role: pod`, or a ServiceMonitor). Here we keep the manifest readable.
- `---` — The YAML separator: three objects (ConfigMap, Deployment, Service) in one file, applied with a single `kubectl apply`.
- `volumeMounts + volumes.configMap` — Mounts the ConfigMap as a real file inside the container. Prometheus expects a prometheus.yml on disk, not an environment variable.
- `kubectl port-forward service/prometheus 9090:9090 &` — A second tunnel, alongside the first. Two different ports: 8000 for the API, 9090 for Prometheus' UI.

> You should see: on http://localhost:9090/targets, the fraud-api job in State UP within 15 seconds.

<a id="lab-17-en"></a>

## 17. Grafana: the two-storey dashboard, and the alert that fires

Prometheus collects, but its UI tells no story. Grafana shows — and above all **alerts**. A single manifest, fully provisioned: the Prometheus datasource, a two-storey dashboard (infra + model) and an alert rule, all described in YAML, versioned like the rest. Nothing to click, everything reads back from Git. Then we provoke the alert: we flood the API with fraudulent transactions, the ALERT-verdict rate spikes, and the rule flips to **firing**. That is model drift — or an attack — seen from the business layer, not from HTTP codes.

```bash
cat > k8s/grafana.yaml <<'EOF'
apiVersion: v1
kind: ConfigMap
metadata:
  name: grafana-datasource
data:
  ds.yaml: |
    apiVersion: 1
    datasources:
      - name: Prometheus
        type: prometheus
        uid: prometheus-ds
        access: proxy
        url: http://prometheus:9090
        isDefault: true
---
apiVersion: v1
kind: ConfigMap
metadata:
  name: grafana-dashboard-provider
data:
  provider.yaml: |
    apiVersion: 1
    providers:
      - name: fraud
        orgId: 1
        type: file
        disableDeletion: false
        editable: true
        options:
          path: /var/lib/grafana/dashboards
---
apiVersion: v1
kind: ConfigMap
metadata:
  name: grafana-dashboard-json
data:
  fraud.json: |
    {
      "uid": "fraud-2storey", "title": "Fraud detection - infra & model", "schemaVersion": 39, "version": 1,
      "time": {"from": "now-15m", "to": "now"}, "refresh": "10s",
      "panels": [
        {"id":1,"title":"Infra - request rate (req/s)","type":"timeseries","gridPos":{"h":8,"w":12,"x":0,"y":0},
         "datasource":{"type":"prometheus","uid":"prometheus-ds"},
         "targets":[{"refId":"A","expr":"sum(rate(http_requests_total[1m]))"}]},
        {"id":2,"title":"Infra - p95 latency (s)","type":"timeseries","gridPos":{"h":8,"w":12,"x":12,"y":0},
         "datasource":{"type":"prometheus","uid":"prometheus-ds"},
         "targets":[{"refId":"A","expr":"histogram_quantile(0.95, sum(rate(http_request_duration_seconds_bucket[1m])) by (le))"}]},
        {"id":3,"title":"Model - verdicts served /s (ALERT vs OK)","type":"timeseries","gridPos":{"h":8,"w":12,"x":0,"y":8},
         "datasource":{"type":"prometheus","uid":"prometheus-ds"},
         "targets":[{"refId":"A","expr":"sum(rate(fraud_verdicts_total[1m])) by (verdict)","legendFormat":"{{verdict}}"}]},
        {"id":4,"title":"Model - fraud-alert ratio","type":"stat","gridPos":{"h":8,"w":12,"x":12,"y":8},
         "datasource":{"type":"prometheus","uid":"prometheus-ds"},
         "targets":[{"refId":"A","expr":"sum(rate(fraud_verdicts_total{verdict=\"ALERT\"}[1m])) / clamp_min(sum(rate(fraud_verdicts_total[1m])), 0.0001)"}]}
      ]
    }
---
apiVersion: v1
kind: ConfigMap
metadata:
  name: grafana-alerting
data:
  alerts.yaml: |
    apiVersion: 1
    groups:
      - orgId: 1
        name: fraud
        folder: fraud
        interval: 30s
        rules:
          - uid: fraud-alert-rate
            title: Model fraud-alert rate abnormally high
            condition: C
            for: 0s
            data:
              - refId: A
                relativeTimeRange: {from: 120, to: 0}
                datasourceUid: prometheus-ds
                model: {refId: A, instant: true, expr: "sum(rate(fraud_verdicts_total{verdict=\"ALERT\"}[1m]))"}
              - refId: C
                datasourceUid: __expr__
                model:
                  refId: C
                  type: threshold
                  expression: A
                  conditions:
                    - evaluator: {type: gt, params: [0.5]}
            labels: {severity: page}
            annotations: {summary: "The model is flagging fraud far above its baseline - possible attack or drift"}
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: grafana
spec:
  replicas: 1
  selector: {matchLabels: {app: grafana}}
  template:
    metadata: {labels: {app: grafana}}
    spec:
      containers:
        - name: grafana
          image: grafana/grafana:11.1.0
          env:
            - {name: GF_SECURITY_ADMIN_PASSWORD, value: "admin"}
            - {name: GF_AUTH_ANONYMOUS_ENABLED, value: "true"}
            - {name: GF_AUTH_ANONYMOUS_ORG_ROLE, value: "Admin"}
          ports: [{containerPort: 3000}]
          volumeMounts:
            - {name: ds, mountPath: /etc/grafana/provisioning/datasources}
            - {name: dashprov, mountPath: /etc/grafana/provisioning/dashboards}
            - {name: dashjson, mountPath: /var/lib/grafana/dashboards}
            - {name: alerting, mountPath: /etc/grafana/provisioning/alerting}
      volumes:
        - {name: ds, configMap: {name: grafana-datasource}}
        - {name: dashprov, configMap: {name: grafana-dashboard-provider}}
        - {name: dashjson, configMap: {name: grafana-dashboard-json}}
        - {name: alerting, configMap: {name: grafana-alerting}}
---
apiVersion: v1
kind: Service
metadata:
  name: grafana
spec:
  selector: {app: grafana}
  ports: [{port: 3000, targetPort: 3000}]
EOF
kubectl apply -f k8s/grafana.yaml
kubectl rollout status deployment/grafana
kubectl port-forward service/grafana 3000:3000 &
```

```bash
# PREREQUISITE: data/sample.csv is block 5's committed sample (its step 6).
# Missing? rebuild it - make_sample.py reads data/creditcard.csv, from block 1.
ls -l data/sample.csv || python scripts/make_sample.py

# a real fraud row from the committed sample - it scores 1.0, verdict ALERT
FRAUD=$(python -c "import pandas as pd, json; d = pd.read_csv('data/sample.csv'); \
f = d[d.Class == 1].iloc[0]; \
print(json.dumps({'time': float(f.Time), 'amount': float(f.Amount), \
**{f'v{i}': float(f[f'V{i}']) for i in range(1, 29)}}))")

# single quotes: the loop must be evaluated INSIDE the pod, not by your shell.
# The payload travels as an env var - never inlined into the script.
kubectl run flood --image=curlimages/curl --restart=Never --env="FRAUD=$FRAUD" --command -- \
  sh -c 'end=$(($(date +%s)+120)); while [ $(date +%s) -lt $end ]; do \
    curl -s -o /dev/null -X POST http://fraud-api/predict \
      -H "Content-Type: application/json" -d "$FRAUD"; done' 

# watch the rule state climb: inactive -> pending -> firing (~50 s)
curl -s -u admin:admin \
  http://localhost:3000/api/prometheus/grafana/api/v1/rules \
  | grep -o '"state":"[a-z]*"'
```

**What each command does**

- `provisioning/datasources` — The Prometheus datasource, described in YAML with a fixed `uid`. Grafana creates it at startup — never by hand in the UI, or it is not in Git.
- `fraud.json` — Infra storey: throughput and p95 latency, from the instrumentator. Model storey: the ALERT/OK verdict rate and the alert ratio, from `fraud_verdicts_total`. Infra can be green while the model goes wild — hence the two storeys.
- `alerts.yaml` — It evaluates `sum(rate(fraud_verdicts_total{verdict="ALERT"}[1m]))` and flips to firing above 0.5 alerts/s. Provisioned, therefore versioned: the alert is part of the code, not a setting forgotten in the UI.
- `ls -l data/sample.csv || python scripts/make_sample.py` — The only prerequisite of this step that comes from another block. `data/sample.csv` is built and committed in **block 5, step 6**; without it the next line dies on `FileNotFoundError: [Errno 2] No such file or directory: 'data/sample.csv'` and the flood never starts. We regenerate it rather than invent one here: the flood only means something if the row sent is a **real** fraud, the one that scores 1.0 with an ALERT verdict — a hand-made transaction would push the wrong counter up. `make_sample.py` re-reads `data/creditcard.csv`, downloaded in block 1: if that one is missing too, replay block 1's step 1.
- `GF_AUTH_ANONYMOUS_ENABLED` — Anonymous Admin access — handy for a demo cluster, banned in production. For real, you add a password and SSO.

> You should see: at `http://localhost:3000`, the "Fraud detection — infra & model" dashboard. The two **infra** panels move straight away; the two **model** panels show "No data" until someone calls `/predict` — the `fraud_verdicts_total` series only exists from the first verdict. They light up during the flood. Then the rule goes from `inactive` to `firing` in about fifty seconds, with the alert ratio at 1. Stop the flood (`kubectl delete pod flood`): a few minutes later, the alert clears.

<a id="lab-18-en"></a>

## 18. The drift sensor: scripts/check_drift.py

The script compares the recent score distribution to a reference (Kolmogorov-Smirnov test) and exits with code 1 if it moved — exactly what a cron job or a CI can turn into an alert. We test it with a manufactured drift; regenerate recent_scores with beta(2, 20) to see the "OK" case.

```bash
cd fraud-detection
source .venv/bin/activate
pip install scipy numpy
mkdir -p scripts data
cat > scripts/check_drift.py <<'EOF'
"""Compare recent prediction scores against a reference distribution (KS test)."""
import json
import sys
from pathlib import Path

import numpy as np
from scipy import stats

REFERENCE = Path("data/reference_scores.json")
RECENT = Path("data/recent_scores.json")
P_THRESHOLD = 0.05


def load_scores(path):
    if not path.exists():
        print(f"missing file: {path}")
        sys.exit(2)
    return np.array(json.loads(path.read_text()))


def main():
    ref = load_scores(REFERENCE)
    recent = load_scores(RECENT)
    ks_stat, p_value = stats.ks_2samp(ref, recent)
    print(f"reference: n={len(ref)}  mean={ref.mean():.3f}  q95={np.quantile(ref, 0.95):.3f}")
    print(f"recent:    n={len(recent)}  mean={recent.mean():.3f}  q95={np.quantile(recent, 0.95):.3f}")
    print(f"KS statistic={ks_stat:.3f}  p-value={p_value:.4f}")
    if p_value < P_THRESHOLD:
        print("ALERT: score distribution has drifted")
        return 1
    print("OK: no significant drift detected")
    return 0


if __name__ == "__main__":
    sys.exit(main())
EOF
python - <<'EOF'
import json
import numpy as np
rng = np.random.default_rng(0)
json.dump(rng.beta(2, 20, 1000).tolist(), open("data/reference_scores.json", "w"))
json.dump(rng.beta(4, 10, 500).tolist(), open("data/recent_scores.json", "w"))
EOF
python scripts/check_drift.py
echo "exit code: $?"
```

**What each command does**

- `source .venv/bin/activate` — This step is the last of day 5: the terminal has often been closed since. Without the venv, `pip install` writes elsewhere (or refuses to write) and `python scripts/check_drift.py` cannot find scipy.
- `pip install scipy numpy` — scipy provides the statistical test, numpy the number arrays. The script won't run without both.
- `stats.ks_2samp(ref, recent)` — The two-sample Kolmogorov-Smirnov test: it measures the gap between two distributions and returns a p-value.
- `p_value < 0.05` — The decision rule: below 5%, the gap is too large to be chance — we call it drift. The threshold is a choice, not a law.
- `rng.beta(2, 20) vs rng.beta(4, 10)` — Two deliberately different distributions: the reference clusters near 0, the "recent" one is shifted upward. The drift is manufactured on purpose.
- `sys.exit(main())` — Makes main()'s return value the process exit code: 1 = alert. That is what a CI job or a cron watches — not the printed text.
- `echo "exit code: $?"` — `$?` is the last command's exit code. The only way to see it without wrapping a script around it.

> You should see: both distributions summarized, the KS test, "ALERT: score distribution has drifted" and exit code: 1.

<a id="lab-19-en"></a>

## 19. Rollback level 1: the application

Suspect number 1: the code. Kubernetes keeps the rollout history — reverse gear is one command, to be rehearsed in calm weather so it is a reflex on the day.

```bash
kubectl rollout history deployment/fraud-api
kubectl rollout undo deployment/fraud-api
kubectl rollout status deployment/fraud-api
kubectl get deployment fraud-api -o wide
```

```bash
# the drill is over: roll forward, or the cluster stays on an image
# built before /metrics existed - and Prometheus goes DOWN
kubectl set image deployment/fraud-api fraud-api=fraud-api:0.3
kubectl rollout status deployment/fraud-api
```

**What each command does**

- `kubectl rollout history deployment/fraud-api` — Lists the revisions Kubernetes keeps. Each `set image` created one: the history was there without you asking.
- `kubectl rollout undo` — Goes back to the previous revision. Through a rolling update, so with no downtime — a rollback is no rougher than a deployment.
- `kubectl get deployment -o wide` — Proof, not promise: read the IMAGES column again to confirm which version runs after the reverse gear.

> You should see: the IMAGES column back to fraud-api:0.2 — the previous version, back in seconds with no downtime — then up to 0.3 again after rolling forward. Never stay on 0.2: it was built **before** step 14, it has no `/metrics` route, and the Prometheus target would go DOWN for the rest of the course.

<a id="lab-20-en"></a>

## 20. Rollback level 2: the model (MLflow alias)

Suspect number 2: the model. Block 4's move: repoint the registry's `@production` alias to the previous version — no rebuild, no manifest. A `rollout restart` forces the pods to reload `models:/fraud-detector@production`. And, as in step 19, the drill ends by **rolling forward**: we do not let block 7 start on a model nobody chose.

```bash
# macOS: AirPlay Receiver holds port 5000, and MLflow then answers
# "MlflowException: API request ... failed with error code 403". Either free
# the port (block 3) or point this line at the port MLflow really listens on.
export MLFLOW_TRACKING_URI="${MLFLOW_TRACKING_URI:-http://localhost:5000}"
echo "talking to MLflow on $MLFLOW_TRACKING_URI"

python - <<'EOF'
import os
from mlflow import MlflowClient

client = MlflowClient(tracking_uri=os.environ.get(
    "MLFLOW_TRACKING_URI", "http://localhost:5000"))
current = client.get_model_version_by_alias("fraud-detector", "production")
print("in production before:", current.version)
if int(current.version) <= 1:
    print("version 1 is already in production: no earlier version to roll back to.")
    raise SystemExit(0)
previous = str(int(current.version) - 1)
client.set_registered_model_alias("fraud-detector", "production", previous)
after = client.get_model_version_by_alias("fraud-detector", "production")
print("in production after:", after.version)
EOF

# only restart if the alias actually moved - SystemExit stopped python, not the shell
kubectl rollout restart deployment/fraud-api
kubectl rollout status deployment/fraud-api

# the restart just killed step 7's tunnel ("lost connection to pod"): rebuild
# it, or the curl below returns NOTHING - empty output, exit code 52
pkill -f "port-forward" || true
kubectl port-forward service/fraud-api 8000:80 &
sleep 2

# the proof: the cluster must announce the SAME version as the registry
curl -s http://localhost:8000/health
```

```bash
# the drill is over: roll the alias FORWARD, exactly as step 19 rolled the
# image forward. Left as is, block 7 would open on the n-1 model, chosen by
# nobody - and nobody would know.
python - <<'EOF'
import os
from mlflow import MlflowClient

client = MlflowClient(tracking_uri=os.environ.get(
    "MLFLOW_TRACKING_URI", "http://localhost:5000"))
versions = client.search_model_versions("name='fraud-detector'")
latest = max(versions, key=lambda v: int(v.version))
client.set_registered_model_alias("fraud-detector", "production", latest.version)
back = client.get_model_version_by_alias("fraud-detector", "production")
print("back in production:", back.version)
EOF

kubectl rollout restart deployment/fraud-api
kubectl rollout status deployment/fraud-api

pkill -f "port-forward" || true
kubectl port-forward service/fraud-api 8000:80 &
sleep 2
curl -s http://localhost:8000/health
```

**What each command does**

- `export MLFLOW_TRACKING_URI="${MLFLOW_TRACKING_URI:-…}"` — The registry URI becomes adjustable instead of being hard-coded in the script. The `${VAR:-default}` form keeps `http://localhost:5000` if you exported nothing, and honours your value otherwise. Useful on macOS: AirPlay Receiver holds port 5000 and intercepts the call, so MLflow answers `MlflowException: API request … failed with error code 403` — a message that never says the word AirPlay. Same cure as in block 3: turn AirPlay Receiver off, or move MLflow to another port and export it here.
- `client.get_model_version_by_alias("fraud-detector", "production")` — Asks the MLflow registry which version currently carries the alias. Read before writing — that's what gives you n-1.
- `if int(current.version) <= 1` — The guard rail. If the alias already sits on version 1, there is no earlier version: the script says so and stops cleanly, instead of aiming at a version 0 that does not exist.
- `client.set_registered_model_alias(…, previous)` — Repoints the `@production` alias to the earlier version. No rebuild, no manifest: the served model changes through a pointer.
- `kubectl rollout restart deployment/fraud-api` — Restarts the pods one by one, with no downtime and no image change. Needed here: the model is loaded at startup, so a restart is what re-reads it.
- `pkill -f "port-forward" ; kubectl port-forward … &` — Two lines without which this step's check checks nothing. The `rollout restart` above replaces the pods: step 7's tunnel loses the one it was attached to and dies — its log prints `error: lost connection to pod`, while the `kubectl` process itself stays alive in the job list. The next `curl` then returns **nothing at all**: empty output, exit code 52. So we rebuild the tunnel **before** measuring, as in step 15.
- `curl -s … /health` — The only observable criterion of this step. "in production after" proves the **registry** moved, not that the **cluster** followed: only `model_version` in `/health` says so. If it answers `local-joblib`, the pods never reached MLflow and the model rollback had no effect. And if it returns nothing at all, the cluster is not at fault: the tunnel is — rebuilt two lines above.
- `max(versions, key=…) puis set_registered_model_alias` — Rolling forward, the mirror image of step 19's `set image … 0.3`. We look for the registered model's highest version and bring `@production` back to it: a rollback drill must not leave the registry on n-1. Without these lines block 6 ends on the old model and block 7 opens serving it, decided by nobody — the worst possible state, because it is invisible.
- `rollout undo vs @production` — The application rollback (step 19) and the model rollback (here) are independent. Knowing which one to run means you identified the real culprit.

> You should see it in two beats. **Rollback**: "in production after" = version n-1, the pods restarting one by one, and above all `curl -s http://localhost:8000/health` returning that **same** number in `model_version`. **Roll forward**: "back in production" = the highest version, and the second `/health` announcing it in turn. That last number is where the block ends — block 7 must open on the current model. Empty output instead of JSON: the tunnel is dead, replay the two `pkill` / `port-forward` lines. `"local-joblib"` instead of a number: your pods never reached MLflow, they serve the model frozen inside the image and repointing the alias changed nothing — see the "When it breaks" box.

<a id="lab-21-en"></a>

## 21. The post-mortem: one page, written in calm weather

The incident is closed, but nothing is learned until something is written. A post-mortem fits on one page and lives in the repo, next to the code: incident, detection, diagnosis, fix, what we change. We are not looking for someone to blame — we are looking for what let the mistake through.

```bash
mkdir -p docs
cat > docs/postmortem.md <<'EOF'
# Post-mortem - fraud-api v0.3

## Incident
What, when, for how long, and who was affected by it.

## Detection
How we found out: an alert, a metric, drift, or a human looking?
How long between the start and the detection?

## Diagnosis
What we believed, what we checked, what turned out to be true.
Culprit: the code (image) or the model (@production alias)?

## Fix
The move actually played: kubectl rollout undo and/or the alias repointed.
How long between detection and back to normal?

## What we change
Two or three concrete actions, each with an owner.
Not "be more careful": a probe, a test, a threshold.
EOF

# now OPEN the file and replace each question by your own answer,
# then - and only then - commit it
git add docs/postmortem.md
git commit -m "docs: post-mortem of the v0.3 incident"
```

**What each command does**

- `docs/postmortem.md` — In the repo, not in a third-party tool. The post-mortem lives with the code it describes, and gets reread at the next incident.
- `## Detection` — The most useful section. An incident spotted by a customer rather than by a metric points at the hole in the monitoring — that is where the block improves.
- `## What we change` — Verifiable actions, with an owner. Without them a post-mortem is a story; with them it is a fix.
- `git commit` — The post-mortem is a deliverable like any other: versioned, dated, rereadable. An uncommitted file disappears within a week.

> You should see: `docs/postmortem.md` committed in the repo, its five sections filled in with your own incident — the one from steps 19 and 20.
