# Bloc bonus — GPU

> **Prérequis matériel.** Ce bloc demande une machine équipée d'une carte
> NVIDIA et de son pilote. Il ne s'exécute ni sur un Mac Apple Silicon, ni
> sur une machine sans GPU : le runtime conteneur n'y existe pas et un
> conteneur n'y voit aucune carte. Les commandes suivent la documentation
> NVIDIA et le cours.
>
> **Hardware prerequisite.** This block requires a machine fitted with an
> NVIDIA card and its driver. It runs neither on an Apple Silicon Mac nor
> on a GPU-less machine: the container runtime doesn't exist there, and a
> container sees no card at all. The commands follow NVIDIA's
> documentation and the course.

## 1. Ce que ce bloc traite, et pourquoi il est autonome

Le bonus quitte le détecteur de fraude : sa régression logistique s'entraîne
en 2 secondes sur CPU, et un GPU n'y changerait rien — sauf la facture. Le
sujet, ici, c'est le calcul lui-même : pourquoi une carte graphique va plus
vite sur certains calculs (multiplication de matrices, deep learning) et pas
sur d'autres, et comment la faire parler depuis un conteneur Docker.

Le site déroule deux actes. Le premier (« l'usine et l'artisan ») pose le
CPU — quelques cœurs polyvalents — face au GPU — des milliers de cœurs
spécialisés, sa propre mémoire (la VRAM) et un seul bus d'accès (le PCIe) —
puis retrace pourquoi ce parallélisme est devenu nécessaire : la fin de la
montée en fréquence au milieu des années 2000 (Herb Sutter, « The Free Lunch
Is Over », 2005), la parenthèse des grappes de PC (Beowulf, 1994 ; ASCI Red,
1997) et l'origine de CUDA, né en habillant des calculs en textures
graphiques avant qu'un vrai langage C n'existe pour le GPU (NVIDIA, 2006).
Le second acte (« le GPU en conteneur ») explique pourquoi Docker isole le
GPU par défaut, comment le NVIDIA Container Toolkit sert de pont, et pourquoi
la même image tourne sur un poste, une VM cliente ou une machine louée à
l'heure sans être reconstruite.

Contrairement aux huit autres dossiers de ce dépôt, celui-ci ne contient ni
`src/`, ni `k8s/`, ni modèle de fraude, ni section « Le README du projet » :
il n'y a pas de projet `fraud-detection` propre à ce bloc, seulement ce que
les huit étapes du site écrivent réellement sur le disque. Sur les huit,
seule l'étape 7 laisse un fichier — `bench.py` — les sept autres installent
un paquet, configurent Docker ou lancent un conteneur, sans rien laisser
derrière elles.

### 1. What this block covers, and why it's self-contained

The bonus leaves the fraud detector behind: its logistic regression
trains in 2 seconds on CPU, and a GPU wouldn't change that — except the
bill. The subject here is computation itself: why a graphics card is
faster at some calculations (matrix multiplication, deep learning) and
not at others, and how to make it speak from inside a Docker container.

The site unfolds in two acts. The first ("the factory and the
craftsman") sets the CPU — a handful of versatile cores — against the
GPU — thousands of specialized cores, its own memory (VRAM), and a
single access bus (PCIe) — then traces why this parallelism became
necessary: the end of frequency scaling in the mid-2000s (Herb Sutter,
"The Free Lunch Is Over", 2005), the PC-cluster interlude (Beowulf,
1994; ASCI Red, 1997), and CUDA's origin, born from dressing up
computations as graphics textures before a real C language existed for
the GPU (NVIDIA, 2006). The second act ("the GPU in a container")
explains why Docker isolates the GPU by default, how the NVIDIA
Container Toolkit acts as a bridge, and why the same image runs on a
workstation, a client VM, or an hourly-rented machine without being
rebuilt.

Unlike the other eight folders in this repository, this one contains no
`src/`, no `k8s/`, no fraud model, and no "The project's README"
section: there is no `fraud-detection` project specific to this block,
only what the site's eight steps actually write to disk. Of the eight,
only step 7 leaves a file behind — `bench.py` — the other seven install
a package, configure Docker, or start a container, without leaving
anything behind.

## 2. Prérequis réels

- Une machine Linux (ou Windows + WSL2) avec un **GPU NVIDIA**, son driver
  installé, et Docker. Le site le dit sans détour : sans carte NVIDIA (Mac
  compris), il faut se contenter de lire les étapes — le raisonnement compte
  autant que l'exécution.
- **Cette machine est un Mac Apple Silicon : aucune des commandes de ce
  dossier n'y fonctionne.** Il n'y a ni carte NVIDIA, ni pilote NVIDIA
  possible sur cette architecture.
- Les commandes `docker run` et `docker pull` de ce guide sont écrites
  **sans** `sudo` : elles supposent que l'utilisateur appartient au groupe
  `docker` (bloc 4, étape 1). Si ce n'est pas le cas, les préfixer par
  `sudo`.
- Le **NVIDIA Container Toolkit** (étapes 3 et 4) est le prérequis
  spécifique au bonus : sans lui, le drapeau `--gpus` de `docker run`
  n'existe pas et un conteneur ne voit jamais la carte de l'hôte.
- Avant l'étape 1, à faire une fois si le dépôt `fraud-detection` de
  l'apprenant n'est pas déjà sur la machine GPU (celle-ci n'étant pas celle
  des sept autres blocs) : `gh auth login`, `gh repo clone
  YOUR_USER/fraud-detection`, `cd fraud-detection`, puis un venv
  (`python3 -m venv .venv && source .venv/bin/activate`) — sans installation
  dedans, PyTorch vivant dans le conteneur de l'étape 8. Ce préambule ne
  concerne pas ce dossier d'exercices : il vise le dépôt personnel de
  l'apprenant, sur une machine GPU distincte.

### 2. Actual prerequisites

- A Linux machine (or Windows + WSL2) with an **NVIDIA GPU**, its driver
  installed, and Docker. The site says so plainly: without an NVIDIA
  card (Mac included), the only option is to read the steps — the
  reasoning matters as much as running them.
- **This machine is an Apple Silicon Mac: none of this folder's
  commands work on it.** There is no NVIDIA card, nor any possible
  NVIDIA driver, on this architecture.
- This guide's `docker run` and `docker pull` commands are written
  **without** `sudo`: they assume the user belongs to the `docker`
  group (block 4, step 1). If that's not the case, prefix them with
  `sudo`.
- The **NVIDIA Container Toolkit** (steps 3 and 4) is the prerequisite
  specific to the bonus: without it, `docker run`'s `--gpus` flag
  doesn't exist, and a container never sees the host's card.
- Before step 1, to do once if the learner's `fraud-detection`
  repository isn't already on the GPU machine (which isn't the same
  machine as the other seven blocks): `gh auth login`, `gh repo clone
  YOUR_USER/fraud-detection`, `cd fraud-detection`, then a venv
  (`python3 -m venv .venv && source .venv/bin/activate`) — with nothing
  installed in it, since PyTorch lives inside step 8's container. This
  preamble doesn't concern this exercises folder: it targets the
  learner's personal repository, on a separate GPU machine.

## 3. Déroulé des étapes

**Étape 1 — vérifier le driver sur l'hôte**

```bash
nvidia-smi
```

Le driver est le seul interlocuteur de la carte ; rien d'autre ne fonctionne
tant que cette commande ne répond pas. La ligne « CUDA Version: 12.x » du
tableau donne le CUDA *maximum* que le driver sait servir — pas un CUDA
installé.

**Étape 2 — lire la fin du repas gratuit sur sa propre machine**

```bash
lscpu | grep -E "^Model name:|^CPU\(s\):|^Core\(s\) per socket:"
```

Aucun privilège, aucune installation. Les 10 GHz annoncés pour 2005 ne sont
jamais arrivés ; les transistors, eux, ont continué d'affluer — on n'en fait
plus des gigahertz, on en fait des cœurs. Hors Linux, le site donne
l'équivalent macOS : `sysctl -n machdep.cpu.brand_string hw.physicalcpu
hw.logicalcpu` (sous WSL2, la commande Linux fonctionne telle quelle).

**Étape 3 — installer le NVIDIA Container Toolkit**

```bash
curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey | \
  sudo gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
curl -s -L https://nvidia.github.io/libnvidia-container/stable/deb/nvidia-container-toolkit.list | \
  sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' | \
  sudo tee /etc/apt/sources.list.d/nvidia-container-toolkit.list
sudo apt-get update
sudo apt-get install -y nvidia-container-toolkit
nvidia-ctk --version
```

Commandes officielles pour Ubuntu / Debian. Le toolkit n'installe aucun
driver : il sait monter celui de l'hôte dans un conteneur, ce qui est très
différent.

**Étape 4 — déclarer le runtime auprès de Docker**

```bash
sudo nvidia-ctk runtime configure --runtime=docker
sudo systemctl restart docker
docker info | grep -i runtimes
```

Le démon Docker ne relit sa configuration qu'au démarrage, d'où le
redémarrage. Sous Docker Desktop (macOS, Windows, WSL2), les deux premières
lignes ne s'appliquent pas telles quelles : il n'y a ni systemd ni démon
local à redémarrer — la configuration passe par Docker Desktop (Settings →
Docker Engine, intégration WSL2 activée sous Windows), et le « redémarrage »
consiste à quitter puis relancer l'application. La troisième ligne reste
valable pour vérifier.

**Étape 5 — le premier conteneur GPU**

```bash
docker run --rm --gpus all nvidia/cuda:12.4.1-base-ubuntu22.04 nvidia-smi
```

`--gpus all` expose toutes les cartes de l'hôte au conteneur — sans lui,
aucun GPU visible, ce qui est le défaut, pas un bug. Sur une machine
partagée, le site recommande `--gpus '"device=0"'` pour ne réserver qu'une
seule carte. L'image `base` est la plus légère de la famille CUDA : juste de
quoi parler à la carte.

**Étape 6 — peser `runtime` contre `devel` avant de choisir**

```bash
docker pull nvidia/cuda:12.4.1-runtime-ubuntu22.04
docker pull nvidia/cuda:12.4.1-devel-ubuntu22.04
docker images nvidia/cuda
```

`-runtime` exécute du CUDA déjà compilé (le cas quasi général) ; `-devel`
ajoute le compilateur `nvcc` et les en-têtes, d'où un poids annoncé environ
trois fois supérieur. Ces deux images ne servent qu'à la pesée : le banc de
l'étape 8 tourne sur `pytorch/pytorch:2.3.1-cuda12.1-cudnn8-runtime`, qui
embarque déjà CUDA et cuDNN. Le site précise que la différence de version
CUDA (12.4.1 ici, 12.1 dans l'image PyTorch) n'est pas un problème : c'est
le driver de l'hôte qui doit être au niveau du CUDA de l'image, jamais
l'inverse.

**Étape 7 — écrire le banc d'essai `bench.py`**

Le fichier est commité tel quel dans ce dossier (voir `bloc-bonus/bench.py`) :
une multiplication de matrices 4096 × 4096, chronométrée sur CPU puis sur
GPU si la carte est visible. Le `torch.cuda.synchronize()` est essentiel :
le GPU travaillant en asynchrone, sans lui on chronomètre l'ordre donné, pas
le calcul fait.

```bash
python3 -m py_compile bench.py
git add bench.py
git commit -m "bench: chrono d'un matmul 4096x4096, CPU puis GPU"
```

**Étape 8 — la course : sans, puis avec `--gpus`**

```bash
docker run --rm -v "$PWD":/work -w /work pytorch/pytorch:2.3.1-cuda12.1-cudnn8-runtime python bench.py
docker run --rm --gpus all -v "$PWD":/work -w /work pytorch/pytorch:2.3.1-cuda12.1-cudnn8-runtime python bench.py
```

Même image, même script, un seul drapeau d'écart. `-v "$PWD":/work -w /work`
monte le dossier courant dans le conteneur sans reconstruire d'image. Le
site rappelle l'honnêteté de la démarche : sur la régression logistique de
la fraude (2 s de CPU au total), ce gain n'existe pas — aucune matrice
géante à paralléliser. Mesurer avant de décider, pas l'inverse.

### 3. Walking through the steps

**Step 1 — check the driver on the host**

```bash
nvidia-smi
```

The driver is the card's only point of contact; nothing else works
until this command answers. The table's "CUDA Version: 12.x" line gives
the *maximum* CUDA the driver can serve — not an installed CUDA.

**Step 2 — read the end of the free lunch on your own machine**

```bash
lscpu | grep -E "^Model name:|^CPU\(s\):|^Core\(s\) per socket:"
```

No privileges, no install needed. The 10 GHz predicted for 2005 never
arrived; transistors, on the other hand, kept pouring in — they no
longer go into gigahertz, they go into cores. Outside Linux, the site
gives the macOS equivalent: `sysctl -n machdep.cpu.brand_string
hw.physicalcpu hw.logicalcpu` (under WSL2, the Linux command works as
is).

**Step 3 — install the NVIDIA Container Toolkit**

```bash
curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey | \
  sudo gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
curl -s -L https://nvidia.github.io/libnvidia-container/stable/deb/nvidia-container-toolkit.list | \
  sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' | \
  sudo tee /etc/apt/sources.list.d/nvidia-container-toolkit.list
sudo apt-get update
sudo apt-get install -y nvidia-container-toolkit
nvidia-ctk --version
```

Official commands for Ubuntu / Debian. The toolkit doesn't install any
driver: it knows how to mount the host's driver into a container, which
is very different.

**Step 4 — register the runtime with Docker**

```bash
sudo nvidia-ctk runtime configure --runtime=docker
sudo systemctl restart docker
docker info | grep -i runtimes
```

The Docker daemon only re-reads its configuration at startup, hence the
restart. Under Docker Desktop (macOS, Windows, WSL2), the first two
lines don't apply as written: there's no systemd and no local daemon to
restart — configuration goes through Docker Desktop (Settings → Docker
Engine, WSL2 integration enabled on Windows), and "restarting" means
quitting and relaunching the application. The third line still holds,
to check.

**Step 5 — the first GPU container**

```bash
docker run --rm --gpus all nvidia/cuda:12.4.1-base-ubuntu22.04 nvidia-smi
```

`--gpus all` exposes all of the host's cards to the container — without
it, no GPU is visible, which is the default, not a bug. On a shared
machine, the site recommends `--gpus '"device=0"'` to reserve only one
card. The `base` image is the lightest of the CUDA family: just enough
to talk to the card.

**Step 6 — weigh `runtime` against `devel` before choosing**

```bash
docker pull nvidia/cuda:12.4.1-runtime-ubuntu22.04
docker pull nvidia/cuda:12.4.1-devel-ubuntu22.04
docker images nvidia/cuda
```

`-runtime` runs already-compiled CUDA (the near-universal case);
`-devel` adds the `nvcc` compiler and the headers, hence a weight
roughly three times higher. These two images are only for the
weigh-in: step 8's benchmark runs on
`pytorch/pytorch:2.3.1-cuda12.1-cudnn8-runtime`, which already bundles
CUDA and cuDNN. The site notes that the CUDA version mismatch (12.4.1
here, 12.1 in the PyTorch image) isn't a problem: it's the host's
driver that needs to be at or above the image's CUDA level, never the
other way round.

**Step 7 — write the `bench.py` benchmark**

The file is committed as is in this folder (see `bloc-bonus/bench.py`):
a 4096 × 4096 matrix multiplication, timed on CPU then on GPU if the
card is visible. `torch.cuda.synchronize()` is essential: since the GPU
works asynchronously, without it you'd be timing the order given, not
the computation done.

```bash
python3 -m py_compile bench.py
git add bench.py
git commit -m "bench: chrono d'un matmul 4096x4096, CPU puis GPU"
```

**Step 8 — the race: without, then with `--gpus`**

```bash
docker run --rm -v "$PWD":/work -w /work pytorch/pytorch:2.3.1-cuda12.1-cudnn8-runtime python bench.py
docker run --rm --gpus all -v "$PWD":/work -w /work pytorch/pytorch:2.3.1-cuda12.1-cudnn8-runtime python bench.py
```

Same image, same script, a single flag apart. `-v "$PWD":/work -w /work`
mounts the current folder into the container without rebuilding an
image. The site is upfront about the honesty of the approach: on the
fraud logistic regression (2 s of CPU total), this gain doesn't exist —
no giant matrix to parallelize. Measure before deciding, not the other
way round.

## 4. Ce qu'on doit voir

Ce qui suit vient des points de contrôle annoncés par le site pour chaque
étape — **rien de tout cela n'a été observé sur cette machine**, faute de
carte NVIDIA (voir l'avertissement en tête de ce fichier).

- Étape 1 : un tableau `nvidia-smi` avec le nom de la carte, la version du
  driver et « CUDA Version: 12.x ». Si « command not found » : installer
  d'abord le driver NVIDIA de la distribution.
- Étape 2 : un nom de puce dont la fréquence annoncée se compte en
  **quelques** gigahertz — pas en dix — et un nombre de cœurs à deux
  chiffres ou plus.
- Étape 3 : l'installation se termine sans erreur, `nvidia-ctk --version`
  répond.
- Étape 4 : la ligne `Runtimes` contient `nvidia` aux côtés de `runc`. En
  cas de « could not select device driver "nvidia" » : rejouer
  `nvidia-ctk runtime configure --runtime=docker` puis
  `systemctl restart docker` — ou, sous Docker Desktop, quitter et relancer
  l'application.
- Étape 5 : le même tableau `nvidia-smi` qu'à l'étape 1, mais imprimé
  depuis l'intérieur du conteneur — le pont fonctionne. En cas de « CUDA
  driver version is insufficient » : mettre le driver à jour, ou prendre
  une image CUDA plus ancienne.
- Étape 6 : deux lignes, même CUDA, et dans la colonne `SIZE`, `-devel` qui
  pèse environ trois fois `-runtime`. Les valeurs absolues dépendent de la
  version d'image — le site demande de les noter telles que l'écran les
  affiche, pas de les deviner.
- Étape 7 : `py_compile` ne doit rien afficher (c'est le succès en Python),
  puis `git` confirme un fichier modifié. C'est le seul contrôle de ce
  dossier qui a réellement été exécuté ici (voir § 5).
- Étape 8 : sans `--gpus`, « cuda not available in this container » et un
  temps CPU par matmul ; avec `--gpus all`, la ligne `cuda` et le speedup
  calculé. Le site annonce un ordre de grandeur d'écart, parfois deux,
  selon la carte et le CPU en face — sans donner de valeur chiffrée à
  l'avance : les deux temps et leur rapport sont le livrable de l'exercice,
  à mesurer sur sa propre machine.

### 4. What you should see

What follows comes from the checkpoints the site announces for each
step — **none of this was observed on this machine**, for lack of an
NVIDIA card (see the warning at the top of this file).

- Step 1: an `nvidia-smi` table with the card's name, the driver
  version, and "CUDA Version: 12.x". If "command not found": install
  the distribution's NVIDIA driver first.
- Step 2: a chip name whose advertised frequency is counted in **a
  few** gigahertz — not ten — and a core count of two digits or more.
- Step 3: the install finishes without error, `nvidia-ctk --version`
  answers.
- Step 4: the `Runtimes` line contains `nvidia` alongside `runc`. If
  "could not select device driver \"nvidia\"": replay
  `nvidia-ctk runtime configure --runtime=docker` then
  `systemctl restart docker` — or, under Docker Desktop, quit and
  relaunch the application.
- Step 5: the same `nvidia-smi` table as in step 1, but printed from
  inside the container — the bridge works. If "CUDA driver version is
  insufficient": update the driver, or use an older CUDA image.
- Step 6: two lines, same CUDA, and in the `SIZE` column, `-devel`
  weighing roughly three times `-runtime`. The absolute values depend
  on the image version — the site asks you to note them exactly as the
  screen shows them, not to guess.
- Step 7: `py_compile` should print nothing (that's success in Python),
  then `git` confirms a modified file. This is the only check in this
  folder that was actually run here (see § 5).
- Step 8: without `--gpus`, "cuda not available in this container" and
  a CPU time per matmul; with `--gpus all`, the `cuda` line and the
  computed speedup. The site announces an order-of-magnitude
  difference, sometimes two, depending on the card and the CPU facing
  it — without giving a numeric value in advance: the two times and
  their ratio are the exercise's deliverable, to be measured on your
  own machine.

## 5. Contrôle effectué sur ce dépôt

```
python3 -m py_compile bloc-bonus/bench.py
```

Résultat : succès, sans sortie. C'est le seul contrôle possible sans GPU, et
il ne vérifie que la syntaxe du fichier — `py_compile` ne détecte ni une
erreur d'exécution ni l'absence de PyTorch (non installé sur cette machine).
Rien de plus n'est prétendu.

### 5. Check performed on this repository

```
python3 -m py_compile bloc-bonus/bench.py
```

Result: success, no output. This is the only check possible without a
GPU, and it only verifies the file's syntax — `py_compile` detects
neither a runtime error nor the absence of PyTorch (not installed on
this machine). Nothing more is claimed.
