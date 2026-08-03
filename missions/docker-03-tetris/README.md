# Mission 03 — Le conteneur qui te répond

**Compte trente minutes.** Prérequis : la mission 01.

Tes trois premières missions ont toutes lancé des conteneurs qui servaient du
réseau : tu ouvrais un navigateur, une page arrivait. Le conteneur ne t'a jamais
regardé taper.

Ici, on va jouer au Tetris dans un conteneur. Le jeu n'est qu'un prétexte : ce
que tu apprends, c'est **pourquoi `docker run` a besoin qu'on lui dise que tu es
un humain devant un clavier**. C'est le drapeau `-it`, celui qu'on recopie sans
le comprendre pendant des mois.

## Étape 1 — Un conteneur qui n'a pas de terminal

```bash
docker run --rm debian:bookworm-slim bash
```

Rien. Pas d'erreur, pas de message, pas de shell : tu récupères ton prompt
immédiatement, comme si rien ne s'était produit.

Pourtant `bash` s'est bien lancé. Il a cherché des commandes à lire sur son
**entrée standard**, n'a trouvé personne au bout du fil, et s'est arrêté. Un
conteneur, par défaut, n'a pas d'entrée : il est fait pour tourner seul, dans un
serveur, sans personne devant.

```bash
docker run --rm -it debian:bookworm-slim bash
```

Cette fois tu es dedans. Le prompt a changé — c'est celui du conteneur. Regarde :

```bash
cat /etc/os-release
ls /
exit
```

Debian, un système de fichiers complet, et ta machine juste derrière. `exit` te
ramène chez toi et le conteneur meurt.

<details>
<summary>« the input device is not a TTY » — Windows, Git Bash</summary>

Git Bash n'est pas un vrai terminal Windows : il ne sait pas fournir le TTY que
`-t` réclame. Préfixe la commande par `winpty`, livré avec Git pour Windows :

```bash
winpty docker run --rm -it debian:bookworm-slim bash
```

Le préfixe vaut pour toutes les commandes `-it` de cette mission, et pour
`docker attach` à l'étape 4. Sous WSL, sous macOS et sous Linux, il n'est jamais
nécessaire — et selon ta version de Docker Desktop, il se peut qu'il ne le soit
pas non plus chez toi : essaie d'abord sans.
</details>

Deux lettres ont tout changé, et elles ne font pas la même chose :

- **`-i`** (*interactive*) branche ton clavier sur l'entrée du conteneur. Sans
  lui, tu peux taper : rien n'arrive.
- **`-t`** (*tty*) fabrique un faux terminal à l'intérieur. Sans lui, le
  programme se croit dans un tuyau : pas de couleurs, pas de largeur d'écran,
  pas de touche lue une par une.

On les écrit ensemble parce qu'un humain a besoin des deux. Une seule des deux
donne à chaque fois un demi-conteneur : muet, ou aveugle.

Valide : `./check.sh 1`

## Étape 2 — Construire l'image du jeu

Ouvre le `Dockerfile` de ce dossier. Trois `TODO`, dont un qui va te résister.

```bash
docker build -t tetris:1.0 .
```

Le deuxième `TODO` demande un dossier. Pour le trouver, cherche où l'installation
a déposé le binaire :

```bash
docker run --rm debian:bookworm-slim sh -c "apt-get update -qq && apt-get install -y -qq vitetris && command -v vitetris || ls /usr/games"
```

Debian range les jeux dans `/usr/games`, et ce dossier n'est pas dans le `PATH`
d'un conteneur minimal. Ta machine, elle, l'y met depuis toujours — c'est le
genre d'évidence que le conteneur ne partage pas.

<details>
<summary>« executable file not found in $PATH »</summary>

C'est exactement l'erreur que le troisième `TODO` provoque si le deuxième est
resté vide. Docker cherche `vitetris` dans les dossiers du `PATH`, et
`/usr/games` n'y est pas.

Deux réparations possibles, toutes deux correctes : ajouter le dossier au `PATH`
avec `ENV`, ou écrire le chemin complet dans le `CMD`. La première est la bonne
habitude — elle vaut aussi pour tout ce que tu lanceras ensuite avec
`docker exec`.
</details>

Valide : `./check.sh 2`

## Étape 3 — Jouer, et d'abord échouer

Lance le jeu comme tu as lancé nginx en mission 01, sans rien de plus :

```bash
docker run --rm --name tetris tetris:1.0
```

L'écran se remplit de caractères bizarres, ou d'un damier immobile. Appuie sur
les flèches : **rien ne bouge**. Le jeu tourne, il dessine, mais tes touches
n'atteignent personne — tu regardes une partie que tu ne joues pas.

Coupe avec `Ctrl+C`. Si ton terminal reste abîmé, `reset` le remet d'aplomb.

```bash
docker run --rm -it --name tetris tetris:1.0
```

Là, tu joues. Les flèches déplacent la pièce, `Échap` ouvre le menu, et c'est
depuis ce menu qu'on quitte proprement.

<details>
<summary>Si le jeu refuse de se fermer</summary>

Depuis un autre terminal :

```bash
docker rm -f tetris
```

Puis `reset` dans le terminal resté en vrac. Un conteneur ne peut pas te
séquestrer : il y a toujours une porte depuis l'extérieur.
</details>

Valide, **pendant que le jeu tourne**, depuis un second terminal :
`./check.sh 3`

## Étape 4 — Le quitter sans le tuer

Un conteneur interactif n'est pas obligé de mourir quand tu t'en vas. Relance le
jeu, **sans `--rm` cette fois** :

```bash
docker run -it --name partie tetris:1.0
```

Joue trois secondes, puis tape `Ctrl+P` **puis** `Ctrl+Q` — l'un après l'autre,
pas ensemble.

```bash
docker ps
```

Tu es sorti, il tourne toujours. Tu viens de **détacher** ton terminal d'un
conteneur vivant, exactement comme on quitte une session `screen` ou `tmux`.

```bash
docker attach partie
```

Te revoilà dans la partie, là où tu l'avais laissée. L'écran met une fraction de
seconde à se redessiner : le jeu redessine à chaque image, pas ton terminal.

Détache-toi à nouveau (`Ctrl+P`, `Ctrl+Q`), puis :

```bash
docker stop partie
docker ps
docker ps -a
```

`docker ps` ne montre rien. `docker ps -a` montre `partie`, à l'état `Exited`.
**Un conteneur arrêté n'est pas un conteneur supprimé** : il occupe encore du
disque, et son nom reste réservé — relance la même commande `--name partie`,
Docker refusera.

```bash
docker rm partie
docker ps -a
```

C'est ce qu'évitait `--rm` dans les étapes précédentes : supprimer le conteneur
dès qu'il s'arrête. Sans lui, on accumule. Pour faire le ménage un jour de
grande lessive :

```bash
docker container prune
```

Valide : `./check.sh 4`

## Terminer

```bash
./check.sh
docker rm -f tetris partie 2>/dev/null
```

Tu sais maintenant lancer un conteneur qui t'écoute, t'en détacher, y revenir, et
distinguer un conteneur arrêté d'un conteneur supprimé. C'est le geste quotidien
du débogage : `docker exec -it mon-conteneur bash` pour aller voir, de
l'intérieur, pourquoi une application ne répond pas.

Ton score, lui, est mort avec le conteneur. La mission 04 — facultative, et
nettement plus spectaculaire — montre l'autre versant : ce qu'on garde dehors
pour que l'image n'ait pas à le contenir.

---

# Mission 03 — The container that answers you

**Allow thirty minutes.** Prerequisite: mission 01.

Your first three missions all ran containers that served the network: you opened
a browser, a page arrived. The container never once watched you type.

Here, we are going to play Tetris in a container. The game is only a pretext:
what you learn is **why `docker run` needs to be told that you are a human at a
keyboard**. That is the `-it` flag, the one everybody copies for months without
understanding it.

## Step 1 — A container with no terminal

```bash
docker run --rm debian:bookworm-slim bash
```

Nothing. No error, no message, no shell: you get your prompt straight back, as
if nothing had happened.

And yet `bash` did start. It looked for commands on its **standard input**,
found nobody at the other end, and stopped. A container, by default, has no
input: it is built to run alone, on a server, with nobody in front of it.

```bash
docker run --rm -it debian:bookworm-slim bash
```

This time you are inside. The prompt changed — it is the container's. Look
around:

```bash
cat /etc/os-release
ls /
exit
```

Debian, a complete filesystem, and your machine right behind it. `exit` brings
you home and the container dies.

<details>
<summary>"the input device is not a TTY" — Windows, Git Bash</summary>

Git Bash is not a real Windows terminal: it cannot provide the TTY that `-t`
asks for. Prefix the command with `winpty`, shipped with Git for Windows:

```bash
winpty docker run --rm -it debian:bookworm-slim bash
```

The prefix applies to every `-it` command in this mission, and to `docker attach`
in step 4. Under WSL, macOS and Linux it is never needed — and depending on your
Docker Desktop version it may not be needed on your machine either: try without
it first.
</details>

Two letters changed everything, and they do not do the same job:

- **`-i`** (*interactive*) wires your keyboard to the container's input. Without
  it, you can type: nothing arrives.
- **`-t`** (*tty*) builds a fake terminal inside. Without it, the program
  believes it sits in a pipe: no colours, no screen width, no keystrokes read
  one at a time.

We write them together because a human needs both. Either one alone gives you
half a container every time: mute, or blind.

Check: `./check.sh 1`

## Step 2 — Build the game's image

Open this folder's `Dockerfile`. Three `TODO`s, and one of them will fight back.

```bash
docker build -t tetris:1.0 .
```

The second `TODO` asks for a folder. To find it, look for where the installation
dropped the binary:

```bash
docker run --rm debian:bookworm-slim sh -c "apt-get update -qq && apt-get install -y -qq vitetris && command -v vitetris || ls /usr/games"
```

Debian keeps games in `/usr/games`, and that folder is not in a minimal
container's `PATH`. Your own machine has always put it there — the kind of
obvious thing a container does not share with you.

<details>
<summary>"executable file not found in $PATH"</summary>

That is exactly the error the third `TODO` produces when the second one was left
empty. Docker looks for `vitetris` in the `PATH` folders, and `/usr/games` is not
among them.

Two possible repairs, both correct: add the folder to `PATH` with `ENV`, or
write the full path in the `CMD`. The first is the good habit — it also covers
everything you later run with `docker exec`.
</details>

Check: `./check.sh 2`

## Step 3 — Play, and fail first

Launch the game the way you launched nginx in mission 01, with nothing more:

```bash
docker run --rm --name tetris tetris:1.0
```

The screen fills with odd characters, or a frozen checkerboard. Press the arrow
keys: **nothing moves**. The game is running, it is drawing, but your keystrokes
reach nobody — you are watching a game you are not playing.

Cut it with `Ctrl+C`. If your terminal stays mangled, `reset` puts it straight.

```bash
docker run --rm -it --name tetris tetris:1.0
```

Now you are playing. Arrow keys move the piece, `Escape` opens the menu, and the
menu is where you quit cleanly.

<details>
<summary>If the game refuses to close</summary>

From another terminal:

```bash
docker rm -f tetris
```

Then `reset` in the terminal left in a mess. A container cannot hold you
hostage: there is always a door from the outside.
</details>

Check, **while the game is running**, from a second terminal: `./check.sh 3`

## Step 4 — Leaving without killing it

An interactive container does not have to die when you walk away. Start the game
again, **without `--rm` this time**:

```bash
docker run -it --name partie tetris:1.0
```

Play for three seconds, then press `Ctrl+P` **then** `Ctrl+Q` — one after the
other, not together.

```bash
docker ps
```

You are out, it is still running. You have just **detached** your terminal from
a living container, exactly as you leave a `screen` or `tmux` session.

```bash
docker attach partie
```

Back in the game, right where you left it. The screen takes a fraction of a
second to redraw: the game redraws every frame, your terminal does not.

Detach again (`Ctrl+P`, `Ctrl+Q`), then:

```bash
docker stop partie
docker ps
docker ps -a
```

`docker ps` shows nothing. `docker ps -a` shows `partie`, `Exited`. **A stopped
container is not a deleted container**: it still takes disk space, and its name
stays reserved — run the same `--name partie` command again and Docker will
refuse.

```bash
docker rm partie
docker ps -a
```

This is what `--rm` was avoiding in the earlier steps: deleting the container as
soon as it stops. Without it, they pile up. For a big cleaning day:

```bash
docker container prune
```

Check: `./check.sh 4`

## Finishing

```bash
./check.sh
docker rm -f tetris partie 2>/dev/null
```

You can now start a container that listens to you, detach from it, come back, and
tell a stopped container from a deleted one. This is the everyday debugging move:
`docker exec -it my-container bash` to go and see, from the inside, why an
application will not answer.

Your score, meanwhile, died with the container. Mission 04 — optional, and
considerably more spectacular — shows the other side: what you keep outside so
that the image does not have to carry it.
