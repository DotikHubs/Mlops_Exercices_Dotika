# Mission 00 — Hello Docker

**À faire avant la formation, chez toi. Compte vingt minutes.**

Cette mission ne demande rien d'autre que d'installer Docker et de lancer une
commande. Son but est qu'aucun d'entre nous ne découvre un problème
d'installation le matin du cours — c'est là que part la première demi-heure.

Il n'y a aucun fichier à écrire.

## Avant de commencer

Tu auras besoin d'un terminal.

- **macOS** : Terminal ou iTerm, déjà installés.
- **Linux** : ton terminal habituel.
- **Windows** : installe **Git Bash** (fourni avec [Git pour
  Windows](https://git-scm.com/download/win)) ou utilise WSL. Les scripts de
  vérification des missions ne fonctionnent pas dans PowerShell.

## Étape 1 — Installer Docker

**macOS et Windows** — télécharge et installe **Docker Desktop** :
<https://www.docker.com/products/docker-desktop/>
Lance-le après l'installation, et attends que son icône indique que le moteur
tourne. Sous Windows, Docker Desktop exige **WSL 2** : c'est lui qui fournit le
noyau Linux, sans quoi rien ne démarre.

**Linux** — n'installe **pas** Docker Desktop : ton noyau est déjà un noyau
Linux, la machine virtuelle qu'il ajoute ne sert à rien. Installe le moteur seul :

```bash
curl -fsSL https://get.docker.com | sh
sudo usermod -aG docker $USER
```

Puis **ferme ta session et rouvre-la** — sans cette étape, chaque commande
`docker` réclamera `sudo`. C'est l'erreur la plus fréquente sous Linux.
La page officielle, si tu préfères les paquets de ta distribution :
<https://docs.docker.com/engine/install/>

```bash
docker --version
```

Tu dois voir un numéro de version. Si la commande est introuvable, Docker n'est
pas installé, ou Docker Desktop n'est pas démarré.

Valide : `./check.sh 1`

## Étape 2 — Vérifier Compose

```bash
docker compose version
```

Compose orchestre plusieurs conteneurs à la fois. Il est livré avec Docker
Desktop, mais on vérifie maintenant : la mission 02 ne fonctionnera pas sans lui.

Attention à l'écriture : `docker compose` en deux mots. L'ancienne commande
`docker-compose` avec un tiret existe encore sur de vieilles installations, et
elle n'a pas exactement le même comportement.

Valide : `./check.sh 2`

## Étape 3 — Ton premier conteneur

```bash
docker run hello-world
```

**Lis ce qui s'affiche.** Ces quelques lignes décrivent exactement ce qui vient
de se passer : ton client Docker a parlé au moteur, le moteur n'avait pas
l'image, il l'a téléchargée depuis un registre distant, il en a créé un
conteneur, et ce conteneur a écrit ce message avant de s'arrêter.

<details>
<summary>D'où vient l'image ? Elle n'était pas sur ta machine il y a dix secondes.</summary>

Du **Docker Hub**, un registre public d'images. La ligne `Unable to find image
'hello-world:latest' locally` suivie de `Pulling from library/hello-world` le
dit : le moteur ne l'a pas trouvée en local, il est allé la chercher.

C'est le mécanisme central de Docker : on ne construit presque jamais depuis
rien, on part d'une image que quelqu'un a publiée.
</details>

Valide : `./check.sh 3`

## Étape 4 — Ce qui reste après

```bash
docker ps
docker ps -a
```

La première commande ne montre rien. La seconde montre ton conteneur
`hello-world`, avec le statut `Exited`.

Un conteneur qui a fini son travail **n'est pas effacé**. Il reste là, arrêté,
jusqu'à ce qu'on le supprime. C'est une source de surprise classique : une
machine qui a servi quelques semaines accumule des dizaines de conteneurs morts.

```bash
docker images
```

L'image, elle aussi, est restée. La prochaine fois que tu lanceras
`hello-world`, il n'y aura plus de téléchargement.

Valide : `./check.sh 4`

## Terminer

```bash
./check.sh
```

Envoie la sortie de cette commande au formateur avant le jour de la formation.
Si quelque chose est rouge, dis-le maintenant — on aura le temps de le régler.

---

# Mission 00 — Hello Docker

**To be done before the training, at home. Allow twenty minutes.**

This mission asks nothing more than installing Docker and running one command.
Its purpose is that none of us discovers an installation problem on the morning
of the course — that is where the first half-hour goes.

There is no file to write.

## Before you start

You will need a terminal.

- **macOS**: Terminal or iTerm, already installed.
- **Linux**: your usual terminal.
- **Windows**: install **Git Bash** (shipped with [Git for
  Windows](https://git-scm.com/download/win)) or use WSL. The missions' check
  scripts do not work in PowerShell.

## Step 1 — Install Docker

**macOS and Windows** — download and install **Docker Desktop**:
<https://www.docker.com/products/docker-desktop/>
Launch it after the installation, and wait until its icon says the engine is
running. On Windows, Docker Desktop requires **WSL 2**: that is what provides
the Linux kernel, without it nothing starts.

**Linux** — do **not** install Docker Desktop: your kernel is already a Linux
kernel, and the virtual machine it adds serves no purpose. Install the engine
alone:

```bash
curl -fsSL https://get.docker.com | sh
sudo usermod -aG docker $USER
```

Then **log out and back in** — without this step, every `docker` command will
ask for `sudo`. It is the most common mistake on Linux.
The official page, if you prefer your distribution's packages:
<https://docs.docker.com/engine/install/>

```bash
docker --version
```

You must see a version number. If the command is not found, Docker is not
installed, or Docker Desktop is not started.

Check: `./check.sh 1`

## Step 2 — Verify Compose

```bash
docker compose version
```

Compose orchestrates several containers at once. It ships with Docker Desktop,
but we check now: mission 02 will not work without it.

Mind the spelling: `docker compose`, two words. The old `docker-compose` command
with a hyphen still exists on older installations, and it does not behave in
exactly the same way.

Check: `./check.sh 2`

## Step 3 — Your first container

```bash
docker run hello-world
```

**Read what is printed.** Those few lines describe exactly what has just
happened: your Docker client talked to the engine, the engine did not have the
image, it downloaded it from a remote registry, it created a container from it,
and that container wrote this message before stopping.

<details>
<summary>Where does the image come from? It was not on your machine ten seconds ago.</summary>

From **Docker Hub**, a public image registry. The line `Unable to find image
'hello-world:latest' locally` followed by `Pulling from library/hello-world`
says it: the engine did not find it locally, so it went and fetched it.

This is Docker's central mechanism: we almost never build from nothing, we start
from an image somebody has published.
</details>

Check: `./check.sh 3`

## Step 4 — What is left afterwards

```bash
docker ps
docker ps -a
```

The first command shows nothing. The second shows your `hello-world` container,
with the `Exited` status.

A container that has finished its work **is not erased**. It stays there,
stopped, until someone removes it. This is a classic surprise: a machine that
has been in use for a few weeks piles up dozens of dead containers.

```bash
docker images
```

The image, too, has stayed. The next time you run `hello-world`, there will be
no download.

Check: `./check.sh 4`

## Wrapping up

```bash
./check.sh
```

Send the output of this command to the trainer before the day of the training.
If anything is red, say so now — we will have time to sort it out.
