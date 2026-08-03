# Mission 04 — corrigé *(bonus)*

```dockerfile
FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
      chocolate-doom xvfb x11vnc novnc websockify procps \
    && ln -sf /usr/share/novnc/vnc.html /usr/share/novnc/index.html \
    && rm -rf /var/lib/apt/lists/*

ENV PATH="/usr/games:${PATH}"

COPY start.sh /usr/local/bin/start.sh
RUN chmod +x /usr/local/bin/start.sh

EXPOSE 6080

CMD ["/usr/local/bin/start.sh"]
```

Ce `Dockerfile` se construit depuis le dossier de la mission, seul endroit où se
trouve le `start.sh` que sa ligne `COPY` réclame. Ce script était fourni : il
n'est pas repris ici.

Les deux `TODO` de forme sont ceux de la mission 03 : la même base minimale, et
le même `ENV PATH="/usr/games:${PATH}"`, puisque Debian range `chocolate-doom`
là où il range `vitetris`. Si cette ligne te surprend encore, le corrigé de la
mission 03 explique pourquoi `${PATH}` y figure.

## La tentation qui ruine la mission

Le troisième `TODO` demande six paquets. Il y en a un septième qui viendrait
naturellement à l'esprit :

```dockerfile
      chocolate-doom freedoom xvfb x11vnc novnc websockify procps
```

L'image se construirait, le jeu se lancerait sans volume, et tout paraîtrait
plus simple. Le `check.sh` de l'étape 3 refuse pourtant cette image, et c'est
volontaire :

```bash
docker run --rm doom:1.0 sh -c 'ls /usr/share/games/doom/*.wad'
```

Cette commande doit échouer. Un moteur pèse quelques mégaoctets et ne change
jamais ; ses données pèsent des dizaines de mégaoctets et changent tout le
temps. Les cimenter ensemble oblige à reconstruire et à redistribuer 850 Mo pour
un niveau de plus. C'est exactement le rapport qu'entretiennent, au bloc 4, le
serveur d'inférence et le modèle qu'il sert — à ceci près qu'un modèle ne montre
pas en trois secondes ce qu'on vient de perdre.

## Les six paquets, et ce que chacun tient

| Paquet | Rôle | Ce qui casse sans lui |
|---|---|---|
| `chocolate-doom` | le moteur de jeu | rien ne tourne |
| `xvfb` | un serveur X qui dessine en mémoire, sans écran | Doom ne trouve aucun display et quitte |
| `x11vnc` | filme ce display et le sert en VNC sur 5900 | l'écran existe, personne ne le voit |
| `novnc` | le client VNC écrit en HTML et JavaScript | le navigateur n'a aucune page à afficher |
| `websockify` | le pont entre le VNC brut et le WebSocket du navigateur | noVNC s'affiche et ne se connecte jamais |
| `procps` | `ps`, `top` et consorts | `docker exec doom ps` répond « not found » |

`procps` n'a aucun rôle dans le jeu, et c'est pour cela qu'il mérite d'être là.
Une image minimale n'embarque pas les outils qui servent à comprendre ce qui s'y
passe :

```bash
docker run --rm debian:bookworm-slim ps
# exec: "ps": executable file not found in $PATH
```

La base de cette mission n'a pas `ps`. Elle n'a pas davantage `curl`, ni `ping`,
ni `ss` — et on ne le découvre jamais au bon moment, mais le jour où un
conteneur de production se tait. L'ajouter est un choix : celui d'une image
qu'on peut ausculter de l'intérieur. Les images *distroless*, à l'autre extrême,
font le choix inverse assumé et se déboguent depuis un conteneur voisin, greffé
sur les mêmes espaces de noms avec `docker debug` ou `kubectl debug`.

## Pourquoi `--no-install-recommends`

Debian distingue les dépendances **nécessaires** des dépendances
**recommandées**, et `apt-get` installe les deux par défaut. Sur cette liste, les
recommandations font venir des paquets de polices, de documentation et d'outils
X11 dont rien ici ne se sert.

Le drapeau reste néanmoins un choix informé, pas un réflexe : il arrive qu'une
recommandation soit ce qui fait fonctionner un logiciel en pratique. Ici, la
mesure est à portée de main.

```bash
docker build -t doom:sansflag - <<'EOF'
FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y \
      chocolate-doom xvfb x11vnc novnc websockify procps \
    && rm -rf /var/lib/apt/lists/*
EOF
docker images | grep doom
```

## Pourquoi un lien symbolique, et pas une copie

```dockerfile
ln -sf /usr/share/novnc/vnc.html /usr/share/novnc/index.html
```

noVNC livre son interface sous le nom `vnc.html`. `websockify --web` sert le
dossier tel quel : sans `index.html`, la racine du site affiche l'index d'un
dossier au lieu du client. Le lien donne une page d'accueil sans dupliquer un
fichier, et le `-f` écrase la cible si elle existe au lieu d'échouer — une
précaution qui coûte deux caractères et survit à une mise à jour du paquet.

Que ce `ln` soit enchaîné au `apt-get` par des `&&` répond à la même règle qu'en
mission 03 : une couche, un état.

## Ce que `EXPOSE 6080` ne fait pas

Rien, sur le plan du réseau. La mission 02 le disait déjà, et cette image en est
la démonstration la plus nette : le port VNC **5900 est ouvert dans le
conteneur, et n'est déclaré nulle part**. Il fonctionne parfaitement — `x11vnc`
et `websockify` se parlent dessus — et reste inatteignable depuis ta machine.

C'est ce qui rend acceptable le `-nopw` de `start.sh` : un serveur VNC sans mot
de passe, sur un port que rien ne publie, n'est joignable que depuis l'intérieur
du conteneur. Publier ce port avec un `-p 5900:5900` retournerait la situation en
une frappe.

## Le `exec` de la dernière ligne de `start.sh`

Trois programmes sont lancés avec `&`, le quatrième avec `exec` :

```sh
exec websockify --web /usr/share/novnc 6080 localhost:5900
```

`exec` **remplace** le script par le programme, au lieu de le lancer à côté.
`websockify` hérite du numéro 1, et le `sh` disparaît. Deux conséquences, les
mêmes qu'au `CMD ["vitetris"]` de la mission 03 : le `SIGTERM` d'un
`docker stop` arrive directement au programme, et la mort de `websockify` arrête
le conteneur — un conteneur vit exactement aussi longtemps que son processus
n° 1.

Vérifie qui porte le numéro 1 :

```bash
docker exec doom ps -eo pid,comm
```

Le corrigé de la mission 03 montre que cet acheminement ne garantit rien à lui
seul : un programme promu n° 1 ignore `SIGTERM` s'il n'a pas de gestionnaire, et
`docker stop` met alors dix secondes. `websockify` en a un, et l'arrêt est
immédiat — mesuré à moins d'une seconde le 2026-08-03 sur macOS arm64, Docker
29.6.1, quand `sleep` dans les mêmes conditions en met dix. C'est la différence
entre un programme écrit pour être un service et un programme qui ne l'est pas.

Le corollaire mérite d'être vu : si `chocolate-doom` s'arrête, **le conteneur
continue de tourner**. Il est lancé en arrière-plan, personne ne le surveille, et
`websockify` n'en sait rien. Tu obtiens un conteneur en bonne santé qui sert un
écran noir. C'est le prix des quatre processus, et la raison pour laquelle la
règle « un processus par conteneur » existe : à un seul, il n'y a pas de mort
silencieuse possible.

## Pourquoi attendre un fichier plutôt qu'une seconde

```sh
until [ -e /tmp/.X11-unix/X99 ]; do sleep 0.2; done
```

`Xvfb` met quelques dizaines de millisecondes à ouvrir sa socket, et Doom échoue
s'il démarre avant. Un `sleep 2` marcherait sur ta machine et échouerait sur une
machine chargée, ou dans une CI, ou le jour où l'image grossit — et il coûterait
deux secondes à chaque démarrage même quand tout est prêt en cinquante
millisecondes.

Attendre la **condition** plutôt que la durée est le même principe que le
`healthcheck` du bloc 4, qui remplace l'espoir que Postgres soit prêt par la
preuve qu'il répond.

## Pourquoi `:ro` sur le volume

```bash
-v "$PWD/wads:/wads:ro"
```

Le jeu lit ses données et n'a aucune raison de les réécrire. Le montage en
lecture seule ne coûte rien, ne demande aucune configuration, et retire au
conteneur un droit dont il ne se sert pas — c'est-à-dire tout ce qu'on peut
demander à une mesure de sécurité.

Le `check.sh` de l'étape 4 le vérifie en lisant le champ `RW` du montage :

```bash
docker inspect -f '{{range .Mounts}}{{.Destination}}:{{.RW}} {{end}}' doom
```

`false` est la bonne réponse. Le raisonnement vaut bien au-delà du jeu : au
bloc 4, un modèle monté dans un serveur d'inférence est exactement dans cette
situation.

## Le conteneur jetable de l'étape 3

```bash
docker run --rm -v "$PWD/wads:/out" debian:bookworm-slim \
  sh -c "apt-get update -qq && apt-get install -y -qq freedoom && cp /usr/share/games/doom/freedoom*.wad /out/"
```

Cette commande n'a rien construit et n'a rien laissé : un conteneur a vécu trente
secondes, installé `freedoom` dans sa propre couche modifiable, copié deux
fichiers de l'autre côté du volume, et disparu avec le `--rm`. Ta machine n'a ni
`freedoom`, ni `apt`, ni la moindre trace de l'opération — et elle a les deux
WAD.

C'est le volume de la mission 02 pris dans l'autre sens. Là, il servait à ce que
Postgres retrouve ses données après un redémarrage ; ici, à ce qu'un conteneur
produise un fichier destiné à lui survivre. Un volume n'est pas un mécanisme de
sauvegarde : c'est un trou dans l'isolement, et il se traverse dans les deux
sens.

C'est aussi le geste le plus réutilisable de cette mission. Compiler avec une
chaîne d'outils qu'on ne veut pas installer, générer un fichier avec une version
de bibliothèque qu'on ne veut pas garder : même commande, autre image.

---

# Mission 04 — solution *(bonus)*

```dockerfile
FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
      chocolate-doom xvfb x11vnc novnc websockify procps \
    && ln -sf /usr/share/novnc/vnc.html /usr/share/novnc/index.html \
    && rm -rf /var/lib/apt/lists/*

ENV PATH="/usr/games:${PATH}"

COPY start.sh /usr/local/bin/start.sh
RUN chmod +x /usr/local/bin/start.sh

EXPOSE 6080

CMD ["/usr/local/bin/start.sh"]
```

This `Dockerfile` builds from the mission folder, the only place holding the
`start.sh` its `COPY` line asks for. That script was provided: it is not
reproduced here.

The two `TODO`s about form are mission 03's: the same minimal base, and the same
`ENV PATH="/usr/games:${PATH}"`, since Debian keeps `chocolate-doom` where it
keeps `vitetris`. If that line still surprises you, mission 03's solution
explains why `${PATH}` belongs in it.

## The temptation that ruins the mission

The third `TODO` asks for six packages. A seventh would come to mind quite
naturally:

```dockerfile
      chocolate-doom freedoom xvfb x11vnc novnc websockify procps
```

The image would build, the game would run with no volume, and everything would
look simpler. Step 3's `check.sh` rejects that image on purpose:

```bash
docker run --rm doom:1.0 sh -c 'ls /usr/share/games/doom/*.wad'
```

That command must fail. An engine weighs a few megabytes and never changes; its
data weighs tens of megabytes and changes constantly. Cementing them together
means rebuilding and redistributing 850 MB for one extra level. It is exactly
the relationship that block 4 sets up between the inference server and the model
it serves — except that a model does not show you in three seconds what you have
just given up.

## The six packages, and what each one holds

| Package | Role | What breaks without it |
|---|---|---|
| `chocolate-doom` | the game engine | nothing runs |
| `xvfb` | an X server drawing into memory, with no screen | Doom finds no display and quits |
| `x11vnc` | films that display and serves it over VNC on 5900 | the screen exists, nobody sees it |
| `novnc` | the VNC client written in HTML and JavaScript | the browser has no page to show |
| `websockify` | the bridge between raw VNC and the browser's WebSocket | noVNC loads and never connects |
| `procps` | `ps`, `top` and friends | `docker exec doom ps` answers "not found" |

`procps` plays no part in the game, and that is exactly why it deserves its
place. A minimal image does not carry the tools you need to understand what
happens inside it:

```bash
docker run --rm debian:bookworm-slim ps
# exec: "ps": executable file not found in $PATH
```

This mission's base has no `ps`. It has no `curl` either, no `ping`, no `ss` —
and you never find out at a convenient moment, but on the day a production
container goes quiet. Adding it is a choice: the choice of an image you can
examine from within. *Distroless* images, at the other extreme, deliberately
choose the opposite and are debugged from a neighbouring container grafted onto
the same namespaces with `docker debug` or `kubectl debug`.

## Why `--no-install-recommends`

Debian distinguishes **required** dependencies from **recommended** ones, and
`apt-get` installs both by default. On this list, the recommendations pull in
font packages, documentation and X11 tools that nothing here uses.

The flag remains an informed choice rather than a reflex: sometimes a
recommendation is what makes a piece of software work in practice. Here, the
measurement is within reach.

```bash
docker build -t doom:sansflag - <<'EOF'
FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y \
      chocolate-doom xvfb x11vnc novnc websockify procps \
    && rm -rf /var/lib/apt/lists/*
EOF
docker images | grep doom
```

## Why a symbolic link, and not a copy

```dockerfile
ln -sf /usr/share/novnc/vnc.html /usr/share/novnc/index.html
```

noVNC ships its interface under the name `vnc.html`. `websockify --web` serves
the folder as it stands: with no `index.html`, the site root shows a directory
listing instead of the client. The link provides a home page without duplicating
a file, and `-f` overwrites the target if it exists instead of failing — a
precaution costing two characters that survives a package update.

That this `ln` is chained to the `apt-get` with `&&` follows mission 03's rule:
one layer, one state.

## What `EXPOSE 6080` does not do

Nothing, as far as the network is concerned. Mission 02 said as much, and this
image is the sharpest demonstration of it: the VNC port **5900 is open inside
the container and declared nowhere**. It works perfectly — `x11vnc` and
`websockify` talk over it — and stays unreachable from your machine.

That is what makes `start.sh`'s `-nopw` acceptable: a VNC server with no
password, on a port nothing publishes, can only be reached from inside the
container. Publishing it with `-p 5900:5900` would reverse that in one
keystroke.

## The `exec` on the last line of `start.sh`

Three programs are started with `&`, the fourth with `exec`:

```sh
exec websockify --web /usr/share/novnc 6080 localhost:5900
```

`exec` **replaces** the script with the program instead of running it alongside.
`websockify` inherits process number 1, and the `sh` is gone. Two consequences,
the same as for mission 03's `CMD ["vitetris"]`: the `SIGTERM` from a
`docker stop` reaches the program directly, and the death of `websockify` stops
the container — a container lives exactly as long as its process number 1.

Check who holds number 1:

```bash
docker exec doom ps -eo pid,comm
```

Mission 03's solution shows that this delivery guarantees nothing on its own: a
program promoted to number 1 ignores `SIGTERM` unless it has a handler, and
`docker stop` then takes ten seconds. `websockify` has one, and the shutdown is
immediate — measured at under a second on 2026-08-03, macOS arm64, Docker
29.6.1, where `sleep` under the same conditions takes ten. That is the
difference between a program written to be a service and a program that is not.

The corollary is worth seeing: if `chocolate-doom` stops, **the container keeps
running**. It was started in the background, nobody watches it, and `websockify`
knows nothing about it. You get a perfectly healthy container serving a black
screen. That is the price of four processes, and the reason the "one process per
container" rule exists: with only one, no death can go unnoticed.

## Why wait for a file rather than for a second

```sh
until [ -e /tmp/.X11-unix/X99 ]; do sleep 0.2; done
```

`Xvfb` takes a few tens of milliseconds to open its socket, and Doom fails if it
starts first. A `sleep 2` would work on your machine and fail on a loaded one,
or in CI, or the day the image grows — and it would cost two seconds on every
start-up even when everything is ready in fifty milliseconds.

Waiting for the **condition** rather than for a duration is the same principle
as block 4's `healthcheck`, which replaces the hope that Postgres is ready with
the proof that it answers.

## Why `:ro` on the volume

```bash
-v "$PWD/wads:/wads:ro"
```

The game reads its data and has no reason to write it back. Mounting read-only
costs nothing, requires no configuration, and removes from the container a right
it never uses — which is everything you can ask of a security measure.

Step 4's `check.sh` verifies it by reading the mount's `RW` field:

```bash
docker inspect -f '{{range .Mounts}}{{.Destination}}:{{.RW}} {{end}}' doom
```

`false` is the right answer. The reasoning reaches well beyond the game: in
block 4, a model mounted into an inference server is in exactly this situation.

## Step 3's disposable container

```bash
docker run --rm -v "$PWD/wads:/out" debian:bookworm-slim \
  sh -c "apt-get update -qq && apt-get install -y -qq freedoom && cp /usr/share/games/doom/freedoom*.wad /out/"
```

That command built nothing and left nothing: a container lived for thirty
seconds, installed `freedoom` into its own writable layer, copied two files
across the volume, and vanished with the `--rm`. Your machine has no `freedoom`,
no `apt`, no trace at all of the operation — and it has both WADs.

This is mission 02's volume running the other way. There, it let Postgres find
its data again after a restart; here, it lets a container produce a file meant
to outlive it. A volume is not a backup mechanism: it is a hole in the
isolation, and it can be crossed in both directions.

It is also the most reusable move in this mission. Compiling with a toolchain
you do not want installed, generating a file with a library version you do not
want to keep: same command, different image.
