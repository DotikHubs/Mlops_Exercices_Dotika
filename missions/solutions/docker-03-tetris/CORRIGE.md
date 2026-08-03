# Mission 03 — corrigé

```dockerfile
FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends vitetris \
    && rm -rf /var/lib/apt/lists/*

ENV PATH="/usr/games:${PATH}"

ENV TERM=xterm-256color

CMD ["vitetris"]
```

## Pourquoi `${PATH}` dans la valeur du `PATH`

C'est le `TODO` qui résiste, et il ne résiste pas là où on croit. Trouver
`/usr/games` demande une minute ; l'écrire correctement demande d'avoir compris
que `ENV` **remplace**, il n'ajoute pas.

```dockerfile
ENV PATH=/usr/games
```

Cette ligne construit une image dans laquelle `ls`, `apt-get`, `bash` et tout
`/usr/bin` sont devenus introuvables. Le jeu se lancerait, et plus rien d'autre.
`${PATH}` reprend la valeur héritée de `debian:bookworm-slim` et met le nouveau
dossier devant.

L'ordre, lui, ne départage rien ici : aucun binaire de `/usr/games` ne porte le
nom d'un binaire système. Il tranche le jour où deux dossiers proposent la même
commande — et c'est alors le premier de la liste qui gagne. Le mettre devant est
un choix ; le savoir en est un autre.

## Pourquoi `ENV` plutôt que le chemin complet dans le `CMD`

`CMD ["/usr/games/vitetris"]` fonctionne, et le `check.sh` l'accepte. Les deux
réparations sont correctes, mais elles ne couvrent pas la même surface.

Le `CMD` ne concerne que le démarrage du conteneur. Le `PATH`, lui, vaut pour
tout ce qui entrera ensuite dans l'image :

```bash
docker exec -it partie vitetris
```

Avec `ENV`, cette commande trouve son binaire. Avec le chemin en dur dans le
`CMD`, il faut le réécrire à chaque fois. C'est la même différence qu'entre
réparer un cas et réparer la cause.

## Pourquoi le `rm -rf` est dans le même `RUN` que le `apt-get`

Cette ligne t'était donnée, et elle vaut d'être lue. L'index des paquets pèse une
quarantaine de mégaoctets, ne sert plus une fois l'installation faite, et sa
suppression doit se produire **dans la même instruction**.

```dockerfile
RUN apt-get update && apt-get install -y vitetris
RUN rm -rf /var/lib/apt/lists/*
```

Écrite en deux temps, l'image ne maigrit pas d'un octet. Chaque instruction
produit une couche, et **une couche ne peut qu'ajouter à celles d'en dessous**.
La seconde enregistre la disparition des fichiers ; la première les contient
toujours, et voyage avec l'image à chaque `docker pull`. Le `&&` n'est pas une
coquetterie de style : c'est ce qui fait qu'un seul état est enregistré.

## Pourquoi `CMD ["vitetris"]` et non `CMD vitetris`

La forme JSON — dite *exec* — lance le binaire directement : il devient le
processus n° 1 du conteneur. La forme sans crochets passe par
`/bin/sh -c vitetris` : `sh` prend le n° 1, et le jeu devient son enfant.

La couche de shell ne se voit pas tant qu'on ne cherche pas à arrêter le
conteneur. `docker stop` envoie un `SIGTERM` au processus n° 1 ; `sh` ne le
transmet pas à son enfant, Docker attend dix secondes, n'obtient rien, et tue
tout au `SIGKILL`.

Cela se mesure sur une image jetable, avec un programme qui annonce ce qu'il
reçoit :

```dockerfile
# app.sh : trap 'echo "SIGTERM reçu"; exit 0' TERM ; puis une boucle infinie
FROM debian:bookworm-slim
COPY app.sh /app.sh
CMD ["/app.sh"]     # forme JSON
# CMD /app.sh       # forme shell
```

| Forme | PID du script | `docker stop` | Le `trap` s'est déclenché |
|---|---|---|---|
| `CMD ["/app.sh"]` | 1 | **1 s** | oui |
| `CMD /app.sh` | 7 | **10 s** | non |

Mesuré le 2026-08-03, macOS arm64, Docker 29.6.1. Le PID 7 est la preuve
directe : `sh` occupe le n° 1 et n'a jamais cédé sa place.

### Mais la forme exec ne suffit pas

Fais l'expérience sur `tetris:1.0` et tu obtiendras dix secondes **dans les deux
formes**. La bonne forme est déjà écrite, et l'arrêt reste lent — parce qu'un
deuxième mécanisme, plus discret, s'ajoute au premier.

Le noyau Linux traite le processus n° 1 à part : **il ne lui applique pas les
actions par défaut des signaux**. Un programme ordinaire meurt sur `SIGTERM`
sans rien avoir à coder ; ce même programme, promu n° 1, l'ignore purement et
simplement s'il n'a pas installé de gestionnaire explicite.

```bash
docker run -d --name lent debian:bookworm-slim sleep 300
time docker stop lent     # dix secondes, pour un sleep, en forme exec
docker rm lent
```

`sleep` n'attend aucun signal. `vitetris` non plus — c'est un jeu, il attend des
touches. Les deux héritent de l'immunité du n° 1 et se font tuer au `SIGKILL`
après le délai de grâce.

Deux règles distinctes, donc, qu'on gagne à ne pas confondre :

- **la forme JSON** décide *qui* reçoit le signal. Elle est toujours le bon
  choix ;
- **le programme lancé** décide *ce qu'il en fait*. Écrire un service destiné à
  tourner en n° 1, c'est lui écrire un gestionnaire de `SIGTERM` — faute de
  quoi chaque redéploiement coûtera dix secondes et un arrêt brutal.

Ici, rien de tout cela ne gêne : on quitte le Tetris par son menu.

## Ce que `-i` et `-t` font vraiment, séparément

Le `check.sh` de l'étape 3 ne cherche pas le drapeau que tu as tapé : il lit ce
que Docker en a fait.

```bash
docker inspect -f '{{.Config.OpenStdin}} {{.Config.Tty}}' tetris
```

- **`OpenStdin`**, que pose `-i`, garde ouverte l'entrée standard du conteneur et
  y branche ton clavier. Sans lui, tes touches n'ont nulle part où aller.
- **`Tty`**, que pose `-t`, alloue un pseudo-terminal dans le conteneur. Sans
  lui, le programme se sait dans un tuyau : il n'attend pas de touche isolée, ne
  demande pas la taille de l'écran, et renonce aux couleurs.

L'étape 3 fait voir la moitié qui manque. Sans `-it`, `vitetris` dessine quand
même — il ne sait pas qu'il est seul — et tu regardes une partie que personne ne
joue. C'est le seul moment de la formation où l'absence d'un drapeau produit une
image à l'écran plutôt qu'une erreur.

## Pourquoi `Ctrl+P` `Ctrl+Q` détache au lieu de quitter

Cette séquence n'atteint jamais le conteneur : elle est interceptée par le
**client** `docker`, qui referme sa liaison et rend la main, en laissant le
processus tourner. `Ctrl+C`, lui, traverse — il devient un `SIGINT` pour le jeu,
qui s'arrête.

La séquence exige `-t`. Sans pseudo-terminal, le client n'a pas de flux de
touches à surveiller : il n'y a rien à intercepter, et seul `docker stop` depuis
un autre terminal ferme la partie.

## Arrêté n'est pas supprimé

C'est la distinction que l'étape 4 installe, et elle explique la moitié des
« Docker ne veut pas » d'un débutant :

```
docker stop partie   →  le processus meurt. Le conteneur reste, à l'état Exited.
docker rm partie     →  le conteneur disparaît. Le nom se libère.
docker run --rm …    →  les deux d'un coup, à la seconde où le processus s'arrête.
```

Un conteneur `Exited` occupe encore sa couche modifiable sur le disque, et il
retient son nom : relancer `--name partie` obtient un refus tant que l'ancien
existe. `docker container prune` fait le ménage de tous ceux qui traînent.

C'est aussi la raison pour laquelle `--rm` n'apparaît pas à l'étape 4 : il faut
un conteneur qui survive à sa propre sortie pour pouvoir le rattacher.

---

# Mission 03 — solution

```dockerfile
FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends vitetris \
    && rm -rf /var/lib/apt/lists/*

ENV PATH="/usr/games:${PATH}"

ENV TERM=xterm-256color

CMD ["vitetris"]
```

## Why `${PATH}` inside the value of `PATH`

This is the `TODO` that fights back, and it does not fight where you expect.
Finding `/usr/games` takes a minute; writing it correctly takes having
understood that `ENV` **replaces** — it does not append.

```dockerfile
ENV PATH=/usr/games
```

That line builds an image in which `ls`, `apt-get`, `bash` and the whole of
`/usr/bin` have become unreachable. The game would start, and nothing else
would. `${PATH}` picks up the value inherited from `debian:bookworm-slim` and
puts the new folder in front of it.

The order settles nothing here: no binary in `/usr/games` shares a name with a
system binary. It settles matters the day two folders offer the same command —
and then the first one in the list wins. Putting it in front is a choice;
knowing that is another.

## Why `ENV` rather than the full path in `CMD`

`CMD ["/usr/games/vitetris"]` works, and `check.sh` accepts it. Both repairs are
correct, but they do not cover the same ground.

`CMD` only concerns the container's start-up. `PATH` applies to everything that
enters the image afterwards:

```bash
docker exec -it partie vitetris
```

With `ENV`, that command finds its binary. With the path hard-coded in `CMD`,
you have to write it out every time. It is the difference between fixing a case
and fixing the cause.

## Why the `rm -rf` sits in the same `RUN` as the `apt-get`

That line was given to you, and it is worth reading. The package index weighs
some forty megabytes, serves no purpose once the install is done, and its
deletion has to happen **within the same instruction**.

```dockerfile
RUN apt-get update && apt-get install -y vitetris
RUN rm -rf /var/lib/apt/lists/*
```

Written in two steps, the image does not lose a single byte. Every instruction
produces a layer, and **a layer can only add to the ones below it**. The second
one records the disappearance of the files; the first still holds them, and
travels with the image on every `docker pull`. The `&&` is not a stylistic
flourish: it is what makes a single state get recorded.

## Why `CMD ["vitetris"]` and not `CMD vitetris`

The JSON form — called *exec* — runs the binary directly: it becomes process
number 1 in the container. The bracket-less form goes through
`/bin/sh -c vitetris`: `sh` takes number 1, and the game becomes its child.

The shell layer stays invisible until you try to stop the container.
`docker stop` sends a `SIGTERM` to process number 1; `sh` does not pass it on to
its child, Docker waits ten seconds, gets nothing, and kills everything with
`SIGKILL`.

This can be measured on a disposable image, with a program that announces what
it receives:

```dockerfile
# app.sh: trap 'echo "SIGTERM received"; exit 0' TERM ; then an infinite loop
FROM debian:bookworm-slim
COPY app.sh /app.sh
CMD ["/app.sh"]     # JSON form
# CMD /app.sh       # shell form
```

| Form | Script's PID | `docker stop` | Did the `trap` fire |
|---|---|---|---|
| `CMD ["/app.sh"]` | 1 | **1 s** | yes |
| `CMD /app.sh` | 7 | **10 s** | no |

Measured on 2026-08-03, macOS arm64, Docker 29.6.1. PID 7 is the direct proof:
`sh` holds number 1 and never gave it up.

### But the exec form is not enough

Try it on `tetris:1.0` and you will get ten seconds **in both forms**. The right
form is already written, and the shutdown is still slow — because a second,
quieter mechanism sits on top of the first.

The Linux kernel treats process number 1 specially: **it does not apply the
default signal actions to it**. An ordinary program dies on `SIGTERM` without
having to code anything; that same program, promoted to number 1, ignores it
outright unless it installed an explicit handler.

```bash
docker run -d --name lent debian:bookworm-slim sleep 300
time docker stop lent     # ten seconds, for a sleep, in exec form
docker rm lent
```

`sleep` expects no signal. Neither does `vitetris` — it is a game, it expects
keystrokes. Both inherit number 1's immunity and get killed with `SIGKILL` once
the grace period runs out.

Two distinct rules, then, worth keeping apart:

- **the JSON form** decides *who* receives the signal. It is always the right
  choice;
- **the program you launch** decides *what it does about it*. Writing a service
  meant to run as number 1 means writing it a `SIGTERM` handler — failing which
  every redeployment costs ten seconds and an abrupt kill.

None of it gets in the way here: you leave Tetris through its menu.

## What `-i` and `-t` really do, separately

Step 3's `check.sh` does not look for the flag you typed: it reads what Docker
made of it.

```bash
docker inspect -f '{{.Config.OpenStdin}} {{.Config.Tty}}' tetris
```

- **`OpenStdin`**, set by `-i`, keeps the container's standard input open and
  wires your keyboard to it. Without it, your keystrokes have nowhere to go.
- **`Tty`**, set by `-t`, allocates a pseudo-terminal inside the container.
  Without it, the program knows it sits in a pipe: it does not wait for single
  keystrokes, does not ask for the screen size, and gives up on colours.

Step 3 lets you see the missing half. Without `-it`, `vitetris` still draws — it
does not know it is alone — and you watch a game nobody is playing. It is the
one moment in the course where a missing flag produces a picture on screen
rather than an error.

## Why `Ctrl+P` `Ctrl+Q` detaches instead of quitting

That sequence never reaches the container: it is caught by the `docker`
**client**, which closes its connection and hands you back the prompt, leaving
the process running. `Ctrl+C` does go through — it becomes a `SIGINT` for the
game, which stops.

The sequence requires `-t`. With no pseudo-terminal, the client has no keystroke
stream to watch: there is nothing to intercept, and only a `docker stop` from
another terminal ends the game.

## Stopped is not deleted

This is the distinction step 4 installs, and it explains half of a beginner's
"Docker will not let me":

```
docker stop partie   →  the process dies. The container stays, in Exited state.
docker rm partie     →  the container is gone. The name is free again.
docker run --rm …    →  both at once, the second the process stops.
```

An `Exited` container still occupies its writable layer on disk, and it holds on
to its name: running `--name partie` again is refused as long as the old one
exists. `docker container prune` clears out everyone still lying around.

It is also why `--rm` is absent from step 4: you need a container that outlives
its own exit before you can reattach to it.
