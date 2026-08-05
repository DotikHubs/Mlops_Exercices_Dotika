# Mission 05 — corrigé

Les quatre fichiers sont à côté de celui-ci, dans leur version finale. Ce
document explique **pourquoi** chacun prend cette forme — c'est la partie qui
sert, la recopie ne laisse rien.

Mesuré le 5 août 2026, macOS arm64, Docker 29.6.1 : image **722 Mo** sur
disque, sept critères au vert.

## `Dockerfile`

```dockerfile
FROM python:3.11-slim AS builder
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir --prefix=/install -r requirements.txt

FROM python:3.11-slim
WORKDIR /app
COPY --from=builder /install /usr/local
COPY api.py .
COPY model.pkl .
RUN adduser --disabled-password --gecos "" apiuser
USER apiuser
EXPOSE 8000
CMD ["uvicorn", "api:app", "--host", "0.0.0.0", "--port", "8000"]
```

### La ligne qui décide de tout : le `CMD`

C'est le seul endroit où l'on peut vraiment se tromper, et l'erreur ne
ressemble pas à une erreur.

```dockerfile
CMD ["python", "api.py"]        # construit, démarre, et ne répond jamais
```

Cette ligne fonctionne. Le conteneur passe `Up`, les journaux annoncent
`Uvicorn running on http://127.0.0.1:8000`, et le navigateur n'obtient rien.
Parce que `api.py` finit par :

```python
uvicorn.run(app, host="127.0.0.1", port=8000)
```

`127.0.0.1` désigne **la machine qui exécute le programme**. Sur un poste, c'est
le poste. Dans un conteneur, c'est **le conteneur** — un espace réseau à lui,
avec sa propre boucle locale. Le service écoute derrière une porte qui ne donne
sur aucun couloir. La publication `-p 8000:8000` est correcte et n'y change
rien : elle branche l'interface externe du conteneur, celle sur laquelle
personne n'écoute.

La preuve, en deux commandes :

```bash
curl localhost:8000/                       # rien, connexion refusée
docker exec fraud python -c "import urllib.request; \
  print(urllib.request.urlopen('http://127.0.0.1:8000/').read())"
# b'{"status":"ok","model_loaded":true}'   # l'API va parfaitement bien
```

En appelant `uvicorn` directement avec `--host 0.0.0.0`, on court-circuite le
`if __name__ == "__main__"` du fichier : il n'est jamais exécuté, et son
`127.0.0.1` ne s'applique pas. `0.0.0.0` veut dire « toutes les interfaces de
cette machine », y compris celle par laquelle on entre.

**On ne modifie pas `api.py` pour autant.** Le fichier reste juste : lancé à la
main sur un poste de développement, écouter `127.0.0.1` est le bon réglage —
c'est même le plus sûr, il n'expose rien au réseau local. Ce qui change, c'est
l'endroit où le programme tourne. La conteneurisation ne consiste pas à
réécrire l'application, mais à décrire correctement son environnement.

### Pourquoi deux étages pour si peu

L'atelier installe dans `/install`, l'image livrée reprend ce dossier et rien
d'autre. Ce qui reste dehors : pip lui-même, ses caches, les métadonnées de
construction. Sur ce projet, l'écart est modeste — les dépendances sont des
paquets précompilés, il n'y a pas de compilateur à jeter. Le geste vaut quand
même, pour deux raisons : il devient décisif dès qu'une dépendance se compile
(et il en arrivera une), et il pose une habitude qui ne coûte que trois lignes.

L'ordre `COPY requirements.txt` **avant** `COPY api.py` compte davantage ici.
Docker met chaque instruction en cache et invalide tout ce qui suit dès qu'une
change. Le code change dix fois par jour, les dépendances trois fois par an :
mettre le code en premier ferait réinstaller pandas et scikit-learn à chaque
correction de faute de frappe.

### L'utilisateur non privilégié

```dockerfile
RUN adduser --disabled-password --gecos "" apiuser
USER apiuser
```

Par défaut, un conteneur exécute son programme en `root`. Ce n'est pas le root
de la machine, mais qui s'échappe du conteneur — par une faille du noyau, un
volume monté trop large — hérite de ces droits. Deux lignes suffisent à ne pas
courir ce risque.

Ici, aucun `chown` n'est nécessaire : ce service **n'écrit rien**. Il lit
`model.pkl` au démarrage et répond. Si un jour il produit un fichier, il faudra
donner à `apiuser` le dossier concerné — mais pas avant, et une permission qu'on
donne sans besoin est une permission de trop.

## `requirements.txt`

```
pandas==3.0.5
scikit-learn==1.9.0
joblib==1.5.3
fastapi==0.141.1
uvicorn==0.52.1
```

Les versions relevées le 5 août 2026 avec `pip freeze`, sur l'environnement qui
a produit le modèle. **Ne les recopiez pas si votre modèle vient d'ailleurs** :
figez celles de votre machine.

Le figeage n'est pas un rite de propreté. Un modèle enregistré par `joblib`
porte la version de scikit-learn qui l'a produit. Rechargé par une version
différente, il émet un `InconsistentVersionWarning` — et selon l'écart, il
échoue franchement. Une image dont les dépendances flottent est une image qui
marche aujourd'hui et qu'on ne sait pas reconstruire demain : exactement ce que
la conteneurisation était censée supprimer.

## `.dockerignore`

```
data/
.venv/
venv/
.git/
**/__pycache__/
```

`data/` est la ligne qui compte : le jeu de données pèse **151 Mo** et l'image
n'en a aucun besoin — elle sert un modèle déjà entraîné. Sans cette ligne, ces
151 Mo partent au démon **à chaque construction**, avant même qu'il lise la
première ligne du Dockerfile. Le `.dockerignore` ne filtre pas ce qui entre dans
l'image : il filtre ce qui est **envoyé**.

Deux noms pour l'environnement virtuel, parce que les outils ne s'accordent pas :
`uv` crée `.venv`, `python -m venv` prend le nom qu'on lui donne, souvent `venv`.

Le double astérisque de `**/__pycache__/` n'est pas décoratif. Les motifs de ce
fichier ne sont pas récursifs : `__pycache__/` seul ne filtre que celui de la
racine et laisse passer tous ceux des sous-dossiers.

## `docker-compose.yml`

```yaml
services:
  api:
    build: .
    image: fraud-api:1.0
    ports:
      - "8000:8000"
    restart: unless-stopped
```

Un seul service, et pas le moindre volume. C'est le point du fichier, et il vaut
qu'on s'y arrête.

Ce que Compose apporte ici n'est pas l'orchestration — il n'y a personne à
orchestrer. C'est que **la commande de lancement devient un fichier versionné**.
Le `docker run -d -p 8000:8000 --name fraud fraud-api:1.0` vivait dans la tête
de celui qui l'avait tapé, ou dans son historique de terminal. Il vit maintenant
dans le dépôt, relu en revue comme n'importe quel texte, et un `git clone` suivi
d'une commande suffit.

**Aucun volume**, parce que ce service ne conserve rien. On le détruit, on le
relance, il est identique — un service *sans état*. C'est une propriété
recherchée, pas un manque : c'est elle qui permet de le déplacer d'une machine à
l'autre, de le dupliquer en dix exemplaires derrière un répartiteur, de le
redémarrer sans précaution. Le jour où il écrira quelque chose qui doit
survivre — un journal de retours, une base — il faudra un volume, et il faudra
alors se demander lequel. Pas avant.

## Ce que le `check.sh` ne vérifie pas

Il regarde sept critères mécaniques. Il ne dira rien de trois choses qui
comptent autant :

- **le nom de l'image** — `fraud-api:1.0` est un contrat, pas une décoration :
  un tag épinglé, jamais `:latest` ;
- **l'ordre des instructions** — un Dockerfile qui passe tous les tests peut
  reconstruire tout le monde à chaque virgule ;
- **ce que vous sauriez expliquer** — si vous ne pouvez pas dire pourquoi
  `0.0.0.0` et pas `127.0.0.1`, la mission n'est pas finie, même en vert.
