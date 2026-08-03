# Mission 04 — Doom dans un conteneur *(bonus)*

**Compte une heure**, dont un long téléchargement. Prérequis : les missions 01
et 03. Celle-ci est facultative : elle n'apporte aucune notion dont le bloc 4
ait besoin. Elle sert à voir jusqu'où va l'isolement d'un conteneur.

Les trois missions précédentes emballaient des programmes faits pour un serveur :
un serveur web, une base, un jeu en mode texte. On va emballer un logiciel
graphique de 1993, et le faire s'afficher dans ton navigateur — sans rien
installer sur ta machine, et sans que ta machine sache qu'elle exécute Doom.

> **À faire avant la session si tu es en salle.** L'image pèse environ 850 Mo.
> Construis-la chez toi : sur un wifi partagé, le téléchargement dure plus
> longtemps que la mission.

Le jeu utilisé est **Freedoom**, un jeu libre sous licence BSD qui tourne sur le
moteur de Doom. Rien de ce que tu vas télécharger n'est le jeu commercial
d'id Software.

## Étape 1 — Le problème, et la seule solution portable

Une application graphique dessine dans une fenêtre, et une fenêtre appartient au
serveur graphique du système. Un conteneur, lui, n'a ni écran, ni carte
graphique, ni serveur graphique.

La méthode qu'on trouve partout sur le web consiste à percer le conteneur pour
lui prêter le serveur graphique de l'hôte. Sous Linux, c'est une ligne. Sous
macOS, il faut installer XQuartz ; sous Windows, VcXsrv, et lui ouvrir un
pare-feu. **En formation, cette méthode perd la moitié de la salle avant le
premier tir.**

On prend l'autre chemin : le conteneur embarque son propre écran, et le diffuse
par le seul client universel — le navigateur. Ouvre `start.sh` et lis-le, tout
y est commenté. Quatre programmes, chacun ne parlant qu'à son voisin :

```
Doom  ->  Xvfb  ->  x11vnc  ->  websockify  ->  ton navigateur
dessine   écran     traduit     emballe le      affiche
          sans      l'écran     VNC dans du
          écran     en VNC      WebSocket
```

C'est beaucoup pour un conteneur : la règle usuelle veut **un processus par
conteneur**, et on en met quatre. La règle tient toujours — mais elle vise les
services qu'on met à l'échelle indépendamment, pas les rouages d'un même
affichage, qui n'ont aucun sens séparés.

## Étape 2 — Construire l'image

Ouvre le `Dockerfile`. Trois `TODO`, dont deux que tu as déjà écrits en
mission 03.

```bash
docker build -t doom:1.0 .
```

Compte deux à cinq minutes. Sur un Mac Apple Silicon comme sur un PC, tous ces
paquets existent en version native : pas d'émulation, pas de ralentissement.

Valide : `./check.sh 2`

## Étape 3 — Lancer sans données, puis fabriquer les données

```bash
docker run --rm -p 6080:6080 doom:1.0
```

Le conteneur refuse de démarrer, et t'explique pourquoi : **il n'y a aucun WAD**.

Un WAD est le fichier de données de Doom — les niveaux, les textures, les sons,
les monstres. Ton image contient le moteur, et rien d'autre. C'est délibéré : un
moteur pèse quelques mégaoctets et ne change jamais, les données pèsent des
dizaines de mégaoctets et changent tout le temps. **Les mettre dans l'image,
c'est reconstruire l'image à chaque nouveau niveau.**

Fabrique le fichier avec un conteneur jetable :

```bash
mkdir -p wads
docker run --rm -v "$PWD/wads:/out" debian:bookworm-slim \
  sh -c "apt-get update -qq && apt-get install -y -qq freedoom && cp /usr/share/games/doom/freedoom*.wad /out/"
ls -lh wads/
```

<details>
<summary>Sous Windows, dans Git Bash</summary>

Git Bash réécrit tout ce qui ressemble à un chemin Unix avant de le passer à
Docker : le `/out` de ton `-v` devient `C:/Program Files/Git/out`, et le montage
atterrit là où tu ne l'attends pas — quand il ne casse pas franchement.
Désactive cette conversion pour la commande :

```bash
MSYS_NO_PATHCONV=1 docker run --rm -v "$PWD/wads:/out" debian:bookworm-slim \
  sh -c "apt-get update -qq && apt-get install -y -qq freedoom && cp /usr/share/games/doom/freedoom*.wad /out/"
```

Ce préfixe vaut pour **toutes** les commandes `-v` de cette mission, y compris
celles des étapes 4 et 5. Sous WSL, sous macOS et sous Linux, il n'a pas lieu
d'être.
</details>

Deux fichiers d'environ 26 Mo chacun, sur **ta** machine. Regarde bien ce que tu
viens de faire : un conteneur a vécu une trentaine de secondes, installé un
paquet, déposé deux fichiers chez toi, et disparu sans laisser de trace. Tu n'as
installé ni `freedoom`, ni `apt`, ni quoi que ce soit.

C'est le volume de la mission 02, dans l'autre sens. Là, il servait à ce que
Postgres garde ses données entre deux redémarrages ; ici, il sert à ce qu'un
conteneur produise un fichier destiné à te survivre. Un volume n'est pas un
mécanisme de sauvegarde : c'est un trou dans l'isolement, et il se traverse dans
les deux sens.

Valide : `./check.sh 3`

## Étape 4 — Jouer

```bash
docker run -d --name doom -p 6080:6080 -v "$PWD/wads:/wads:ro" doom:1.0
```

Trois choses à voir dans cette commande :

- `-p 6080:6080` — le seul port publié. Le port VNC 5900 existe **dans** le
  conteneur, mais il n'en sort pas : personne sur ton réseau ne peut l'atteindre.
- `-v "$PWD/wads:/wads:ro"` — ton dossier `wads/` apparaît dans le conteneur.
- `:ro` — *read-only*. Le jeu n'a aucune raison d'écrire dans ses données ; on ne
  lui en donne pas le droit. C'est gratuit, et ça devrait être un réflexe.

Ouvre <http://localhost:6080>, clique **Connect**, puis clique dans l'image pour
lui donner le clavier.

Flèches pour se déplacer, `Ctrl` pour tirer, `Espace` pour ouvrir les portes,
`Échap` pour le menu. Si tu n'y touches pas, le jeu joue tout seul : c'est la
démo enregistrée de 1993.

Pendant que ça tourne, va voir ce qu'il y a dedans :

```bash
docker exec doom ps -eo pid,comm
```

Les quatre programmes de `start.sh`, plus le `ps` que tu viens de lancer. Le
`websockify` porte le PID 1 : c'est celui qui a remplacé le script avec `exec`,
et sa mort arrêterait le conteneur.

Valide, sans arrêter le conteneur : `./check.sh 4`

## Étape 5 — Changer de jeu sans changer d'image

```bash
docker rm -f doom
docker run -d --name doom -p 6080:6080 -v "$PWD/wads:/wads:ro" \
  -e WAD=/wads/freedoom2.wad doom:1.0
```

Recharge <http://localhost:6080> : d'autres niveaux, d'autres textures. **La même
image, au bit près.** Un fichier a changé de côté du volume, et une variable
d'environnement a dit lequel prendre.

C'est le patron qu'on retrouvera au bloc 4 avec le modèle de détection de
fraude : l'image contient le code qui sait servir un modèle, le modèle arrive
d'ailleurs, et on en change sans reconstruire quoi que ce soit. Doom le rend
visible en trois secondes — un modèle, non.

## Terminer

```bash
./check.sh
docker rm -f doom
```

L'image occupe 850 Mo. Si tu ne comptes pas y revenir :

```bash
docker image rm doom:1.0
```

Le dossier `wads/` reste chez toi ; il n'est pas versionné, le `.gitignore` de
ce dossier s'en charge.

Ce que tu viens d'emballer — un moteur, un serveur graphique, un serveur VNC et
un pont web, dans un fichier de trente lignes que n'importe qui peut relancer à
l'identique — est la promesse de Docker prise au mot. Le bloc 4 en fera un usage
plus sobre, et nettement moins amusant.

---

# Mission 04 — Doom in a container *(bonus)*

**Allow one hour**, most of it a long download. Prerequisites: missions 01 and
03. This one is optional: it teaches nothing block 4 depends on. It is here to
show how far a container's isolation goes.

The three previous missions packaged programs built for a server: a web server, a
database, a text-mode game. We are going to package a graphical piece of software
from 1993, and make it appear in your browser — without installing anything on
your machine, and without your machine knowing it is running Doom.

> **Do this before the session if you are in a classroom.** The image weighs
> about 850 MB. Build it at home: on shared wifi, the download takes longer than
> the mission.

The game used is **Freedoom**, a free BSD-licensed game running on the Doom
engine. Nothing you are about to download is id Software's commercial game.

## Step 1 — The problem, and the only portable answer

A graphical application draws into a window, and a window belongs to the system's
display server. A container has no screen, no graphics card, and no display
server.

The method you find everywhere online punches a hole in the container to lend it
the host's display server. On Linux, that is one line. On macOS you must install
XQuartz; on Windows, VcXsrv, plus a firewall rule. **In a classroom, that method
loses half the room before the first shot is fired.**

We take the other road: the container carries its own screen, and broadcasts it
through the one universal client — the browser. Open `start.sh` and read it,
every line is commented. Four programs, each talking only to its neighbour:

```
Doom  ->  Xvfb  ->  x11vnc  ->  websockify  ->  your browser
draws     screen    turns       wraps VNC       displays
          with no   that into   into a
          screen    VNC         WebSocket
```

That is a lot for one container: the usual rule says **one process per
container**, and we are running four. The rule still holds — but it is about
services you scale independently, not about the cogs of a single display, which
mean nothing apart.

## Step 2 — Build the image

Open the `Dockerfile`. Three `TODO`s, two of which you already wrote in
mission 03.

```bash
docker build -t doom:1.0 .
```

Two to five minutes. On an Apple Silicon Mac as on a PC, every one of these
packages exists natively: no emulation, no slowdown.

Check: `./check.sh 2`

## Step 3 — Run it without data, then make the data

```bash
docker run --rm -p 6080:6080 doom:1.0
```

The container refuses to start, and tells you why: **there is no WAD**.

A WAD is Doom's data file — the levels, textures, sounds, monsters. Your image
holds the engine, and nothing else. That is deliberate: an engine weighs a few
megabytes and never changes, the data weighs tens of megabytes and changes all
the time. **Putting it in the image means rebuilding the image for every new
level.**

Make the file with a disposable container:

```bash
mkdir -p wads
docker run --rm -v "$PWD/wads:/out" debian:bookworm-slim \
  sh -c "apt-get update -qq && apt-get install -y -qq freedoom && cp /usr/share/games/doom/freedoom*.wad /out/"
ls -lh wads/
```

<details>
<summary>On Windows, in Git Bash</summary>

Git Bash rewrites anything that looks like a Unix path before handing it to
Docker: the `/out` in your `-v` becomes `C:/Program Files/Git/out`, and the mount
lands somewhere you did not expect — when it does not break outright. Turn that
conversion off for the command:

```bash
MSYS_NO_PATHCONV=1 docker run --rm -v "$PWD/wads:/out" debian:bookworm-slim \
  sh -c "apt-get update -qq && apt-get install -y -qq freedoom && cp /usr/share/games/doom/freedoom*.wad /out/"
```

That prefix applies to **every** `-v` command in this mission, including those in
steps 4 and 5. Under WSL, macOS and Linux, it has no reason to exist.
</details>

Two files of about 26 MB each, on **your** machine. Look closely at what you just
did: a container lived for thirty seconds, installed a package, dropped two files
at your place, and vanished without a trace. You installed neither `freedoom`,
nor `apt`, nor anything else.

This is mission 02's volume, running the other way. There, it kept Postgres's
data alive between restarts; here, it lets a container produce a file meant to
outlive it. A volume is not a backup mechanism: it is a hole in the isolation,
and it can be crossed in both directions.

Check: `./check.sh 3`

## Step 4 — Play

```bash
docker run -d --name doom -p 6080:6080 -v "$PWD/wads:/wads:ro" doom:1.0
```

Three things to notice in that command:

- `-p 6080:6080` — the only published port. VNC's port 5900 exists **inside** the
  container, but never leaves it: nobody on your network can reach it.
- `-v "$PWD/wads:/wads:ro"` — your `wads/` folder appears inside the container.
- `:ro` — read-only. The game has no reason to write into its own data, so we do
  not grant it the right. It costs nothing, and it should be a reflex.

Open <http://localhost:6080>, click **Connect**, then click inside the image to
give it the keyboard.

Arrow keys to move, `Ctrl` to shoot, `Space` to open doors, `Escape` for the
menu. Leave it alone and the game plays itself: that is the recorded demo
from 1993.

While it runs, go and see what is inside:

```bash
docker exec doom ps -eo pid,comm
```

The four programs from `start.sh`, plus the `ps` you just ran. `websockify` holds
PID 1: it is the one that replaced the script with `exec`, and its death would
stop the container.

Check, without stopping the container: `./check.sh 4`

## Step 5 — Change the game without changing the image

```bash
docker rm -f doom
docker run -d --name doom -p 6080:6080 -v "$PWD/wads:/wads:ro" \
  -e WAD=/wads/freedoom2.wad doom:1.0
```

Reload <http://localhost:6080>: different levels, different textures. **The same
image, bit for bit.** One file changed on the volume's side, and an environment
variable said which one to take.

This is the pattern block 4 will use with the fraud detection model: the image
holds the code that knows how to serve a model, the model comes from elsewhere,
and you swap it without rebuilding anything. Doom makes it visible in three
seconds — a model does not.

## Finishing

```bash
./check.sh
docker rm -f doom
```

The image takes up 850 MB. If you are not coming back to it:

```bash
docker image rm doom:1.0
```

The `wads/` folder stays on your machine; it is not versioned, this folder's
`.gitignore` sees to that.

What you have just packaged — an engine, a display server, a VNC server and a web
bridge, in a thirty-line file anyone can replay identically — is Docker's promise
taken literally. Block 4 will make a soberer, and markedly less entertaining, use
of it.
