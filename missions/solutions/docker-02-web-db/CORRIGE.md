# Mission 02 — corrigé

## `web/Dockerfile`

```dockerfile
FROM python:3.12-slim

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY app.py .

EXPOSE 5000
CMD ["python", "app.py"]
```

### Pourquoi `requirements.txt` est copié avant `app.py`

Chaque instruction d'un `Dockerfile` produit une **couche**, et Docker réutilise
les couches inchangées. Dans cet ordre, modifier `app.py` n'invalide que la
dernière couche : le `pip install` n'est pas rejoué. En copiant tout d'un bloc
avant l'installation, la moindre modification du code relancerait le
téléchargement de toutes les dépendances — quarante secondes au lieu de deux, à
chaque rebuild.

C'est l'optimisation la plus rentable d'un `Dockerfile`, et la plus souvent
oubliée.

### Pourquoi `--no-cache-dir`

`pip` conserve les paquets téléchargés dans un cache qui ne sert plus une fois
l'image construite, mais qui reste dans la couche et gonfle l'image. Le drapeau
l'évite.

### Ce que fait `EXPOSE`, et ce qu'il ne fait pas

`EXPOSE 5000` est **une déclaration d'intention**, lue par les humains et par
certains outils. Il n'ouvre aucun port. Seul `-p` du `docker run`, ou `ports:`
du compose, publie réellement un port. Retirer `EXPOSE` ne casserait rien — le
laisser documente l'image.

## `compose.yml`

```yaml
services:
  web:
    build: ./web
    ports:
      - "8080:5000"
    environment:
      DB_HOST: db
      DB_NAME: catalogue
      DB_USER: catalogue
      DB_PASSWORD: catalogue
    depends_on:
      - db

  db:
    image: postgres:16
    environment:
      POSTGRES_USER: catalogue
      POSTGRES_PASSWORD: catalogue
      POSTGRES_DB: catalogue
    volumes:
      - ./db/init.sql:/docker-entrypoint-initdb.d/init.sql:ro
      - pgdata:/var/lib/postgresql/data

volumes:
  pgdata:
```

### Pourquoi `DB_HOST: db` et jamais une adresse IP

Compose crée un réseau pour les services d'un même fichier et y fournit une
résolution de noms : le nom du service **est** le nom d'hôte. L'adresse IP d'un
conteneur, elle, est attribuée à sa création et change à la suivante — un
`compose.yml` qui en contient une fonctionne le jour où on l'écrit et casse le
lendemain.

C'est aussi pourquoi `localhost` ne convient pas : dans le conteneur `web`,
`localhost` désigne le conteneur `web`. Chaque conteneur a sa propre boucle
locale.

### Ce que `depends_on` garantit — et ce qu'il ne garantit pas

Il garantit l'**ordre de démarrage** : `db` est lancé avant `web`. Il ne garantit
pas que PostgreSQL soit prêt à accepter une connexion quand `web` démarre :
l'initialisation prend quelques secondes de plus.

Une application de production traite ce cas en réessayant sa connexion. Le bloc 4
de la formation va plus loin avec un `healthcheck` et `condition:
service_healthy`, qui font attendre Compose jusqu'à ce que la base réponde
vraiment.

### Deux montages qui n'ont rien à voir

```yaml
- ./db/init.sql:/docker-entrypoint-initdb.d/init.sql:ro
- pgdata:/var/lib/postgresql/data
```

La première ligne monte **un fichier de ta machine** en lecture seule : c'est un
*bind mount*, le contenu vient de ton disque et tu le vois dans ton éditeur.

La seconde monte **un volume nommé** : `pgdata` n'est pas un chemin — pas de `./`
— mais un espace géré par Docker, hors de ton arborescence, qui survit à la
destruction du conteneur. C'est le sens de la section `volumes:` au premier
niveau : elle le déclare.

Sans elle, Postgres écrit dans la couche modifiable du conteneur, détruite avec
lui. Avec elle, `docker compose down` puis `up` retrouve les données. Il faut
`down -v` pour les effacer volontairement — et c'est aussi ce qu'il faut faire
pour que `init.sql` rejoue, puisqu'il n'est exécuté que sur une base vide.

---

# Mission 02 — solution

## `web/Dockerfile`

```dockerfile
FROM python:3.12-slim

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY app.py .

EXPOSE 5000
CMD ["python", "app.py"]
```

### Why `requirements.txt` is copied before `app.py`

Every instruction in a `Dockerfile` produces a **layer**, and Docker reuses the
layers that have not changed. In this order, editing `app.py` invalidates only
the last layer: the `pip install` is not replayed. Copying everything in one go
before the install would make the slightest code change re-download every
dependency — forty seconds instead of two, on every rebuild.

It is the most profitable optimisation in a `Dockerfile`, and the most often
forgotten.

### Why `--no-cache-dir`

`pip` keeps the packages it downloads in a cache that serves no purpose once
the image is built, but that stays in the layer and inflates the image. The
flag avoids it.

### What `EXPOSE` does, and what it does not

`EXPOSE 5000` is **a statement of intent**, read by humans and by some tools.
It opens no port. Only `-p` on `docker run`, or `ports:` in the compose file,
actually publishes a port. Removing `EXPOSE` would break nothing — keeping it
documents the image.

## `compose.yml`

```yaml
services:
  web:
    build: ./web
    ports:
      - "8080:5000"
    environment:
      DB_HOST: db
      DB_NAME: catalogue
      DB_USER: catalogue
      DB_PASSWORD: catalogue
    depends_on:
      - db

  db:
    image: postgres:16
    environment:
      POSTGRES_USER: catalogue
      POSTGRES_PASSWORD: catalogue
      POSTGRES_DB: catalogue
    volumes:
      - ./db/init.sql:/docker-entrypoint-initdb.d/init.sql:ro
      - pgdata:/var/lib/postgresql/data

volumes:
  pgdata:
```

### Why `DB_HOST: db` and never an IP address

Compose creates a network for the services of a single file and provides name
resolution on it: the service name **is** the host name. A container's IP
address, on the other hand, is assigned when it is created and changes at the
next creation — a `compose.yml` that carries one works the day it is written
and breaks the day after.

It is also why `localhost` will not do: inside the `web` container,
`localhost` means the `web` container. Every container has its own loopback.

### What `depends_on` guarantees — and what it does not

It guarantees the **start-up order**: `db` is launched before `web`. It does
not guarantee that PostgreSQL is ready to accept a connection when `web`
starts: initialisation takes a few more seconds.

A production application handles that case by retrying its connection. Block 4
of the training goes further with a `healthcheck` and `condition:
service_healthy`, which make Compose wait until the database really answers.

### Two mounts that have nothing in common

```yaml
- ./db/init.sql:/docker-entrypoint-initdb.d/init.sql:ro
- pgdata:/var/lib/postgresql/data
```

The first line mounts **a file from your machine**, read-only: that is a *bind
mount*, its content comes from your disk and you can see it in your editor.

The second mounts **a named volume**: `pgdata` is not a path — no `./` — but a
space managed by Docker, outside your own tree, that outlives the destruction
of the container. That is what the top-level `volumes:` section means: it
declares it.

Without it, Postgres writes into the container's writable layer, destroyed
along with it. With it, `docker compose down` then `up` finds the data again.
It takes `down -v` to erase it deliberately — and that is also what it takes
for `init.sql` to replay, since it only runs on an empty database.
