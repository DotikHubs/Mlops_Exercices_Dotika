# Mission 01 — Ton premier conteneur

**Compte quarante-cinq minutes.** Prérequis : la mission 00.

Ici, tout est écrit. Tu tapes les commandes, et tu **regardes ce qui se passe** —
c'est le seul effort qu'on te demande. Un seul fichier est à compléter, et il
ne fait que deux lignes.

À la fin, tu sauras faire la différence entre une **image** et un **conteneur**,
et tu auras construit la tienne.

## Étape 1 — Lancer un conteneur que tu n'as pas fabriqué

```bash
docker run -d -p 8080:80 nginx:alpine
```

Ouvre <http://localhost:8080> : le serveur web nginx te répond, sans que tu
l'aies jamais installé.

Trois choses se sont produites : l'image `nginx:alpine` a été téléchargée, un
conteneur en a été créé, et le port 80 de ce conteneur a été branché sur le port
8080 de ta machine.

- `-d` : *detached*. Le conteneur tourne en arrière-plan et te rend la main.
- `-p 8080:80` : **à gauche ton port, à droite le sien.**

<details>
<summary>Pourquoi 8080:80 et pas 80:80 ?</summary>

Le port 80 de ta machine est réservé, et souvent déjà pris — sous macOS et
Linux, s'y attacher demande les droits administrateur. Le port 8080 est libre,
et par convention celui du développement.

Le conteneur, lui, ne sait rien de tout ça : nginx y écoute sur 80, comme
toujours. La correspondance entre les deux mondes est faite par `-p`, et par
rien d'autre. C'est pour ça qu'on peut lancer dix conteneurs nginx sur la même
machine — ils écoutent tous sur 80 chez eux, sur dix ports différents chez toi.
</details>

```bash
docker ps
```

Une ligne : ton conteneur, son image, son âge, ses ports, et un nom que Docker a
tiré au sort faute que tu en aies donné un.

Valide : `./check.sh 1`

## Étape 2 — Le tuer, et constater ce qui survit

```bash
docker logs $(docker ps -q --filter ancestor=nginx:alpine)
```

Les journaux du conteneur : chaque visite de la page y a laissé une ligne.

```bash
docker stop $(docker ps -q --filter ancestor=nginx:alpine)
docker rm   $(docker ps -aq --filter ancestor=nginx:alpine)
docker ps -a
```

Le conteneur n'existe plus. Recharge <http://localhost:8080> : plus rien.

```bash
docker images
```

**L'image, elle, est toujours là.** C'est la distinction centrale de Docker :

- une **image** est une recette figée, en lecture seule, qu'on télécharge ou
  qu'on construit ;
- un **conteneur** est une exécution de cette recette, jetable, qu'on crée et
  qu'on détruit sans conséquence.

```bash
docker run -d -p 8080:80 nginx:alpine
```

Cette fois, aucun téléchargement : l'image était déjà là. Puis arrête-le à
nouveau, l'étape suivante a besoin du port 8080.

```bash
docker rm -f $(docker ps -q --filter ancestor=nginx:alpine)
```

Valide : `./check.sh 2`

## Étape 3 — Mettre ta page dans ton image

Ouvre le fichier `Dockerfile` de ce dossier. Il contient deux `TODO`.

Le premier demande une image de base : celle que tu viens d'utiliser deux fois.
Le second demande le chemin du fichier à copier, tel qu'il est rangé dans ce
dossier — la destination, elle, t'est donnée.

```bash
docker build -t ma-page:1.0 .
```

- `-t ma-page:1.0` : le nom et l'étiquette de l'image que tu fabriques.
- `.` : **le contexte de construction**, c'est-à-dire le dossier envoyé au
  moteur Docker. C'est depuis ce dossier que ton `COPY` cherche ses fichiers —
  raison pour laquelle un chemin absolu de ta machine n'y fonctionnerait pas.

```bash
docker run -d -p 8080:80 --name ma-page ma-page:1.0
```

Ouvre <http://localhost:8080>. Si tu vois ta page, c'est gagné. Si tu vois la
page d'accueil de nginx, ton `COPY` a déposé le fichier au mauvais endroit.

<details>
<summary>Si tu vois encore la page d'accueil de nginx</summary>

nginx sert ce qui se trouve dans `/usr/share/nginx/html/`. Ta ligne `COPY` doit
y déposer `index.html`, et écraser celui que l'image contient déjà. Vérifie le
chemin **source** : il est relatif au dossier de construction, et `index.html`
n'est pas à la racine de ce dossier.
</details>

Valide : `./check.sh 3`

## Étape 4 — Deux conteneurs, une seule image

```bash
docker run -d -p 8081:80 --name ma-page-bis ma-page:1.0
docker ps
docker images
```

Deux lignes dans `docker ps`. Une seule ligne pour `ma-page` dans
`docker images`.

<http://localhost:8080> et <http://localhost:8081> servent la même page, depuis
deux conteneurs indépendants, issus d'une image unique. Tu peux en tuer un sans
toucher à l'autre.

C'est ce qui rend Docker utile en production : l'image est construite une fois,
et on en lance autant d'exemplaires que la charge l'exige.

Valide : `./check.sh 4`

## Terminer

```bash
./check.sh
docker rm -f ma-page ma-page-bis
```

Tu sais construire une image et lancer un conteneur. La mission 02 te redemandera
exactement ce geste — mais devant un fichier vide, et avec une seconde machine à
joindre.

---

# Mission 01 — Your first container

**Allow forty-five minutes.** Prerequisite: mission 00.

Everything here is written out for you. You type the commands, and you **watch
what happens** — that is the only effort we ask of you. A single file has to be
completed, and it is only two lines long.

By the end, you will be able to tell an **image** from a **container**, and you
will have built your own.

## Step 1 — Run a container you did not build

```bash
docker run -d -p 8080:80 nginx:alpine
```

Open <http://localhost:8080>: the nginx web server answers you, without your
ever having installed it.

Three things happened: the `nginx:alpine` image was downloaded, a container was
created from it, and port 80 of that container was wired to port 8080 of your
machine.

- `-d`: *detached*. The container runs in the background and hands the prompt
  back to you.
- `-p 8080:80`: **your port on the left, its port on the right.**

<details>
<summary>Why 8080:80 and not 80:80?</summary>

Port 80 on your machine is reserved, and often already taken — on macOS and
Linux, binding to it requires administrator rights. Port 8080 is free, and by
convention the development one.

The container knows nothing about any of this: nginx listens on 80 inside it, as
always. The correspondence between the two worlds is made by `-p`, and by
nothing else. That is why you can run ten nginx containers on the same machine —
they all listen on 80 at home, on ten different ports at yours.
</details>

```bash
docker ps
```

One line: your container, its image, its age, its ports, and a name Docker drew
at random since you gave it none.

Check: `./check.sh 1`

## Step 2 — Kill it, and see what survives

```bash
docker logs $(docker ps -q --filter ancestor=nginx:alpine)
```

The container logs: every visit to the page left a line there.

```bash
docker stop $(docker ps -q --filter ancestor=nginx:alpine)
docker rm   $(docker ps -aq --filter ancestor=nginx:alpine)
docker ps -a
```

The container no longer exists. Reload <http://localhost:8080>: nothing.

```bash
docker images
```

**The image is still there.** This is Docker's central distinction:

- an **image** is a frozen, read-only recipe, downloaded or built;
- a **container** is one run of that recipe, disposable, created and destroyed
  without consequence.

```bash
docker run -d -p 8080:80 nginx:alpine
```

This time, no download: the image was already there. Then stop it again, the
next step needs port 8080.

```bash
docker rm -f $(docker ps -q --filter ancestor=nginx:alpine)
```

Check: `./check.sh 2`

## Step 3 — Put your page inside your image

Open the `Dockerfile` in this folder. It holds two `TODO`s.

The first asks for a base image: the one you have just used twice. The second
asks for the path of the file to copy, as it sits in this folder — the
destination is given to you.

```bash
docker build -t ma-page:1.0 .
```

- `-t ma-page:1.0`: the name and tag of the image you are building.
- `.`: **the build context**, that is, the folder sent to the Docker engine.
  It is from that folder that your `COPY` looks for its files — which is why an
  absolute path from your machine would not work there.

```bash
docker run -d -p 8080:80 --name ma-page ma-page:1.0
```

Open <http://localhost:8080>. If you see your page, you won. If you see the
nginx welcome page, your `COPY` dropped the file in the wrong place.

<details>
<summary>If you still see the nginx welcome page</summary>

nginx serves whatever sits in `/usr/share/nginx/html/`. Your `COPY` line must
drop `index.html` there, and overwrite the one the image already contains. Check
the **source** path: it is relative to the build folder, and `index.html` is not
at the root of that folder.
</details>

Check: `./check.sh 3`

## Step 4 — Two containers, a single image

```bash
docker run -d -p 8081:80 --name ma-page-bis ma-page:1.0
docker ps
docker images
```

Two lines in `docker ps`. A single line for `ma-page` in `docker images`.

<http://localhost:8080> and <http://localhost:8081> serve the same page, from
two independent containers, built from one single image. You can kill one
without touching the other.

That is what makes Docker useful in production: the image is built once, and you
launch as many copies of it as the load demands.

Check: `./check.sh 4`

## Finishing

```bash
./check.sh
docker rm -f ma-page ma-page-bis
```

You know how to build an image and run a container. Mission 02 will ask you for
exactly that same move — but in front of an empty file, and with a second
machine to reach.
