# Mission 02 — Faire parler deux conteneurs

**Compte une heure trente.** Prérequis : la mission 01.

Tu disposes d'une petite application web qui affiche un catalogue de livres, et
d'une base de données PostgreSQL. Les deux existent. Aucune des deux ne sait que
l'autre existe.

**Ta mission : les faire tourner chacune dans son conteneur, et les faire se
parler.**

Tu ne toucheras pas une ligne de code applicatif. Tout se joue dans deux fichiers
que tu vas écrire toi-même : `web/Dockerfile` et `compose.yml`. Ils sont livrés
vides, avec le contrat à respecter en commentaire.

## Ce qu'il y a dans le dossier

```
web/app.py            fourni — l'application. Ne la modifie pas.
web/requirements.txt  À TOI. Deux lignes, données à l'étape 1.
web/Dockerfile        À TOI.
db/init.sql           fourni — la table livres et douze ouvrages.
compose.yml           À TOI.
check.sh              le vérificateur. Une cible par étape.
```

Chaque étape se valide par `./check.sh N`. Il te dira ce qui ne va pas, pas
comment le réparer — c'est le travail.

Deux indices repliés t'attendent à chaque étape difficile. Ouvre le premier
quand tu tournes en rond depuis dix minutes. Le second quand tu tournes en rond
depuis vingt.

## Étape 1 — Le conteneur web, tout seul

### D'abord, déclarer les dépendances

`app.py` importe deux bibliothèques que Python n'a pas d'origine : **Flask**, qui
sert la page, et **psycopg**, le pilote qui parle à PostgreSQL. Une image Python
nue ne les contient pas ; ton `Dockerfile` devra les installer, et il ira les
lire dans un fichier que tu dois écrire.

Crée `web/requirements.txt` avec exactement ces deux lignes :

```
flask==3.1.0
psycopg[binary]==3.2.3
```

Deux détails qui ne s'inventent pas, et qu'on te donne pour cette raison :

- **Les versions sont épinglées.** Sans elles, la même image construite dans six
  mois n'embarquerait pas le même code — et c'est précisément ce que la
  conteneurisation est censée empêcher.
- **`psycopg[binary]`, pas `psycopg`.** Le suffixe entre crochets réclame la
  version précompilée. Sans lui, pip essaie de compiler le pilote depuis ses
  sources, et l'image `python:3.12-slim` n'a ni compilateur C ni en-têtes
  PostgreSQL : tu récolterais un mur d'erreurs qui n'apprend rien sur Docker.

### Ensuite, l'image

Écris `web/Dockerfile`, construis l'image, lance-la.

```bash
docker build -t catalogue-web ./web
docker run -d -p 8080:5000 --name catalogue-web-seul catalogue-web
```

Ouvre <http://localhost:8080>.

**La page s'affiche, et t'annonce que la base est injoignable. C'est le résultat
attendu.** Ton conteneur fonctionne ; il est simplement seul au monde. Une
application ne trouve pas une base de données parce qu'elle en a envie.

<details>
<summary>Indice 1 — je ne sais pas par quoi commencer</summary>

Un `Dockerfile` répond toujours aux mêmes questions, dans cet ordre : de quelle
image je pars, où je travaille, ce que j'installe, ce que je copie, ce que je
lance au démarrage.

Le contrat en tête du fichier te donne l'image de base et la commande de
démarrage. Il te reste à décider **dans quel ordre** copier `requirements.txt` et
`app.py` — et ce n'est pas indifférent.
</details>

<details>
<summary>Indice 2 — mon build échoue, ou le conteneur s'arrête aussitôt</summary>

Trois causes, par ordre de fréquence :

- `docker logs catalogue-web-seul` dit `ModuleNotFoundError: flask` : les
  dépendances ne sont pas installées. Il te manque un `RUN pip install -r
  requirements.txt`, et le `requirements.txt` doit avoir été copié avant.
- `python: can't open file 'app.py'` : ton `CMD` cherche le fichier là où tu ne
  l'as pas déposé. Un `WORKDIR` évite ce genre de surprise.
- Le conteneur tourne mais rien ne répond : `app.py` écoute sur 5000 dans le
  conteneur. La gauche du `-p` est ton port, la droite est le sien.
</details>

Valide : `./check.sh 1`, puis `docker rm -f catalogue-web-seul` — l'étape 3 aura
besoin du port 8080.

## Étape 2 — La base, toute seule

Sans écrire de fichier, lance PostgreSQL à la main. L'image officielle
`postgres:16` accepte trois variables d'environnement pour se configurer au
premier démarrage, et exécute tout ce qu'elle trouve dans
`/docker-entrypoint-initdb.d/`.

Le contrat, rappelé dans `compose.yml` : utilisateur `catalogue`, mot de passe
`catalogue`, base `catalogue`.

<details>
<summary>Indice 1 — comment passe-t-on une variable d'environnement à docker run ?</summary>

Avec `-e NOM=valeur`, autant de fois que nécessaire. Et pour déposer un fichier
de ta machine dans le conteneur : `-v /chemin/absolu/sur/ta/machine:/chemin/dans/le/conteneur`.

Le chemin de gauche doit être **absolu**. `$(pwd)/db/init.sql` t'évite de le
taper en entier.
</details>

<details>
<summary>Indice 2 — la commande complète</summary>

```bash
docker run -d --name catalogue-db \
  -e POSTGRES_USER=catalogue \
  -e POSTGRES_PASSWORD=catalogue \
  -e POSTGRES_DB=catalogue \
  -v "$(pwd)/db/init.sql:/docker-entrypoint-initdb.d/init.sql:ro" \
  postgres:16
```

Puis, pour regarder ce qu'il y a dedans :

```bash
docker exec -it catalogue-db psql -U catalogue -d catalogue -c "select * from livres;"
```
</details>

Valide : `./check.sh 2`

**Constate l'état des lieux avant de continuer :** deux conteneurs tournent sur
ta machine. Ils ne se voient pas. C'est le problème de l'étape suivante.

```bash
docker rm -f catalogue-db
```

## Étape 3 — Les faire se parler

Écris `compose.yml`. Deux services : `web`, construit depuis `./web`, et `db`,
tiré de `postgres:16`.

```bash
docker compose up -d --build
```

Ouvre <http://localhost:8080>. Les douze ouvrages doivent s'afficher.

La difficulté est ailleurs que dans la syntaxe : **quelle valeur donner à
`DB_HOST` ?** Ce n'est ni `localhost` — dans le conteneur web, `localhost`
désigne le conteneur web lui-même — ni une adresse IP, qui changerait à la
prochaine recréation du conteneur.

<details>
<summary>Indice 1 — quelle est l'adresse de la base, vue depuis le conteneur web ?</summary>

Compose place tous les services d'un même fichier sur un réseau commun, et y
installe une résolution de noms. Dans ce réseau, chaque service est joignable
par **le nom que tu lui as donné dans `compose.yml`**.

Tu as appelé ton service de base de données d'une certaine façon. C'est ça, son
nom d'hôte.
</details>

<details>
<summary>Indice 2 — la structure du fichier</summary>

```yaml
services:
  web:
    build: ./web
    ports:
      - "8080:5000"
    environment:
      DB_HOST: db          # le nom du service, pas une IP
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
```

`depends_on` contrôle l'**ordre de démarrage**, pas la disponibilité : Compose
lance `db` avant `web`, mais n'attend pas que PostgreSQL soit prêt à répondre.
Si la page affiche encore l'erreur juste après le `up`, recharge-la dans
quelques secondes.
</details>

Valide : `./check.sh 3`

## Étape 4 — Que les données survivent

```bash
docker compose down
docker compose up -d
```

Recharge la page. **Les douze ouvrages sont revenus** — mais uniquement parce que
`init.sql` a rejoué sur une base neuve. Pour t'en convaincre, ajoute une ligne
avant de recommencer :

```bash
docker compose exec db psql -U catalogue -d catalogue \
  -c "insert into livres (titre, auteur, annee) values ('Mon livre', 'Moi', 2026);"
docker compose down
docker compose up -d
docker compose exec db psql -U catalogue -d catalogue \
  -c "select * from livres where titre = 'Mon livre';"
```

Zéro ligne. Ton travail a disparu avec le conteneur.

Un conteneur est jetable — c'est sa qualité, tu l'as vue en mission 01. Mais une
base de données ne peut pas l'être. Il faut ranger ses fichiers ailleurs que dans
le conteneur.

<details>
<summary>Indice 1 — où PostgreSQL écrit-il ses données ?</summary>

Dans `/var/lib/postgresql/data`, à l'intérieur du conteneur. C'est ce dossier
qu'il faut faire survivre.

Docker sait maintenir un espace de stockage indépendant du cycle de vie des
conteneurs, et le rebrancher au même endroit sur un conteneur neuf. Cherche du
côté des **volumes nommés**, à distinguer du montage de fichier que tu as déjà
fait pour `init.sql`.
</details>

<details>
<summary>Indice 2 — les deux endroits à modifier</summary>

Dans le service `db`, une ligne de plus sous `volumes`, et une section
`volumes:` au premier niveau du fichier — même niveau d'indentation que
`services:` :

```yaml
services:
  db:
    volumes:
      - ./db/init.sql:/docker-entrypoint-initdb.d/init.sql:ro
      - pgdata:/var/lib/postgresql/data

volumes:
  pgdata:
```

À gauche du `:`, un nom sans barre oblique — c'est ce qui distingue un volume
nommé d'un montage de dossier. Docker le crée, le garde, et te le rend au
prochain `up`.

Il te faudra un `docker compose down -v` une seule fois pour repartir propre :
tant que l'ancien volume existe, `init.sql` ne rejouera pas.
</details>

Valide : `./check.sh 4` — cette cible arrête et relance ta pile, elle te
demandera confirmation.

## Terminer

```bash
./check.sh
docker compose down -v
```

Ce que tu viens de construire — une application et sa base, deux conteneurs, un
réseau, un volume — est exactement la forme du système que tu conteneuriseras au
bloc 4, avec l'API de détection de fraude à la place du catalogue.

Il te reste la mission 03, courte : tes conteneurs ont jusqu'ici servi du
réseau, aucun ne t'a jamais écouté taper.

---

# Mission 02 — Making two containers talk

**Allow an hour and a half.** Prerequisite: mission 01.

You are given a small web application that displays a book catalogue, and a
PostgreSQL database. Both exist. Neither knows the other one does.

**Your mission: run each of them in its own container, and make them talk to
each other.**

You will not touch a single line of application code. Everything happens in two
files you will write yourself: `web/Dockerfile` and `compose.yml`. They ship
empty, with the contract to honour written in comments.

## What is in the folder

```
web/app.py            provided — the application. Do not modify it.
web/requirements.txt  YOURS. Two lines, given in step 1.
web/Dockerfile        YOURS.
db/init.sql           provided — the livres table and twelve books.
compose.yml           YOURS.
check.sh              the checker. One target per step.
```

Each step is validated with `./check.sh N`. It will tell you what is wrong, not
how to fix it — that part is the work.

Two folded hints wait for you at every hard step. Open the first one when you
have been going in circles for ten minutes. The second one when you have been
going in circles for twenty.

## Step 1 — The web container, on its own

### First, declare the dependencies

`app.py` imports two libraries Python does not ship with: **Flask**, which serves
the page, and **psycopg**, the driver that talks to PostgreSQL. A bare Python
image contains neither; your `Dockerfile` will have to install them, and it will
read them from a file you have to write.

Create `web/requirements.txt` with exactly these two lines:

```
flask==3.1.0
psycopg[binary]==3.2.3
```

Two details you could not have guessed, which is why we hand them to you:

- **The versions are pinned.** Without them, the same image built six months
  from now would not carry the same code — precisely what containerisation is
  meant to prevent.
- **`psycopg[binary]`, not `psycopg`.** The bracketed suffix asks for the
  prebuilt version. Without it, pip tries to compile the driver from source, and
  the `python:3.12-slim` image has neither a C compiler nor the PostgreSQL
  headers: you would earn a wall of errors that teaches nothing about Docker.

### Then, the image

Write `web/Dockerfile`, build the image, run it.

```bash
docker build -t catalogue-web ./web
docker run -d -p 8080:5000 --name catalogue-web-seul catalogue-web
```

Open <http://localhost:8080>.

**The page loads, and tells you the database is unreachable. That is the
expected result.** Your container works; it is simply alone in the world. An
application does not find a database just because it would like to.

<details>
<summary>Hint 1 — I do not know where to start</summary>

A `Dockerfile` always answers the same questions, in this order: which image do
I start from, where do I work, what do I install, what do I copy, what do I run
at startup.

The contract at the top of the file gives you the base image and the startup
command. What is left for you to decide is **in which order** to copy
`requirements.txt` and `app.py` — and it is not a matter of taste.
</details>

<details>
<summary>Hint 2 — my build fails, or the container stops right away</summary>

Three causes, in order of frequency:

- `docker logs catalogue-web-seul` says `ModuleNotFoundError: flask`: the
  dependencies are not installed. You are missing a `RUN pip install -r
  requirements.txt`, and `requirements.txt` must have been copied before it.
- `python: can't open file 'app.py'`: your `CMD` looks for the file where you
  did not put it. A `WORKDIR` avoids that kind of surprise.
- The container runs but nothing answers: `app.py` listens on 5000 inside the
  container. The left side of `-p` is your port, the right side is its own.
</details>

Validate: `./check.sh 1`, then `docker rm -f catalogue-web-seul` — step 3 will
need port 8080.

## Step 2 — The database, on its own

Without writing any file, start PostgreSQL by hand. The official `postgres:16`
image accepts three environment variables to configure itself on first startup,
and runs whatever it finds in `/docker-entrypoint-initdb.d/`.

The contract, restated in `compose.yml`: user `catalogue`, password `catalogue`,
database `catalogue`.

<details>
<summary>Hint 1 — how do you pass an environment variable to docker run?</summary>

With `-e NAME=value`, as many times as needed. And to place a file from your
machine inside the container: `-v /absolute/path/on/your/machine:/path/in/the/container`.

The left-hand path must be **absolute**. `$(pwd)/db/init.sql` saves you from
typing it out in full.
</details>

<details>
<summary>Hint 2 — the full command</summary>

```bash
docker run -d --name catalogue-db \
  -e POSTGRES_USER=catalogue \
  -e POSTGRES_PASSWORD=catalogue \
  -e POSTGRES_DB=catalogue \
  -v "$(pwd)/db/init.sql:/docker-entrypoint-initdb.d/init.sql:ro" \
  postgres:16
```

Then, to look at what is inside:

```bash
docker exec -it catalogue-db psql -U catalogue -d catalogue -c "select * from livres;"
```
</details>

Validate: `./check.sh 2`

**Take stock before moving on:** two containers are running on your machine.
They cannot see each other. That is the problem of the next step.

```bash
docker rm -f catalogue-db
```

## Step 3 — Making them talk

Write `compose.yml`. Two services: `web`, built from `./web`, and `db`, pulled
from `postgres:16`.

```bash
docker compose up -d --build
```

Open <http://localhost:8080>. The twelve books must appear.

The difficulty lies elsewhere than in the syntax: **what value should `DB_HOST`
take?** It is neither `localhost` — inside the web container, `localhost` means
the web container itself — nor an IP address, which would change the next time
the container is recreated.

<details>
<summary>Hint 1 — what is the address of the database, seen from the web container?</summary>

Compose puts all the services of a same file on a shared network, and provides
name resolution on it. On that network, each service is reachable by **the name
you gave it in `compose.yml`**.

You called your database service something. That is its hostname.
</details>

<details>
<summary>Hint 2 — the structure of the file</summary>

```yaml
services:
  web:
    build: ./web
    ports:
      - "8080:5000"
    environment:
      DB_HOST: db          # the service name, not an IP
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
```

`depends_on` controls the **startup order**, not availability: Compose starts
`db` before `web`, but does not wait for PostgreSQL to be ready to answer. If
the page still shows the error right after the `up`, reload it in a few seconds.
</details>

Validate: `./check.sh 3`

## Step 4 — Making the data survive

```bash
docker compose down
docker compose up -d
```

Reload the page. **The twelve books are back** — but only because `init.sql`
replayed on a brand-new database. To convince yourself, add a row before
starting over:

```bash
docker compose exec db psql -U catalogue -d catalogue \
  -c "insert into livres (titre, auteur, annee) values ('Mon livre', 'Moi', 2026);"
docker compose down
docker compose up -d
docker compose exec db psql -U catalogue -d catalogue \
  -c "select * from livres where titre = 'Mon livre';"
```

Zero rows. Your work vanished along with the container.

A container is disposable — that is its virtue, you saw it in mission 01. But a
database cannot be. Its files have to live somewhere other than in the
container.

<details>
<summary>Hint 1 — where does PostgreSQL write its data?</summary>

In `/var/lib/postgresql/data`, inside the container. That is the folder that has
to survive.

Docker knows how to maintain a storage space independent from the life cycle of
containers, and to plug it back at the same place on a brand-new container. Look
towards **named volumes**, to be distinguished from the file mount you already
did for `init.sql`.
</details>

<details>
<summary>Hint 2 — the two places to change</summary>

In the `db` service, one more line under `volumes`, and a `volumes:` section at
the top level of the file — same indentation level as `services:`:

```yaml
services:
  db:
    volumes:
      - ./db/init.sql:/docker-entrypoint-initdb.d/init.sql:ro
      - pgdata:/var/lib/postgresql/data

volumes:
  pgdata:
```

On the left of the `:`, a name with no slash — that is what tells a named volume
apart from a folder mount. Docker creates it, keeps it, and hands it back to you
on the next `up`.

You will need a `docker compose down -v` once, to start clean: as long as the
old volume exists, `init.sql` will not replay.
</details>

Validate: `./check.sh 4` — this target stops and restarts your stack, it will
ask you to confirm.

## Finishing

```bash
./check.sh
docker compose down -v
```

What you have just built — an application and its database, two containers, a
network, a volume — is exactly the shape of the system you will containerise in
block 4, with the fraud detection API in place of the catalogue.

Mission 03 is still waiting, and it is short: so far your containers have served
the network, and not one of them has ever listened to you type.
