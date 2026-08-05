# Missions autonomes

Des exercices courts, indépendants du fil rouge de la formation. On les fait
seul, dans l'ordre, en s'autocorrigeant avec le `check.sh` de chaque dossier.

| Mission | Ce qu'elle apprend | Durée | Quand |
|---|---|---|---|
| [`docker-00-hello`](docker-00-hello/) | installer Docker, lancer un premier conteneur | 20 min | avant la formation |
| [`docker-01-premier-conteneur`](docker-01-premier-conteneur/) | image et conteneur, `build`, `run`, publication de port | 45 min | avant le bloc 4 |
| [`docker-02-web-db`](docker-02-web-db/) | deux services, réseau, variables d'environnement, volume | 1 h 30 | avant le bloc 4 |
| [`docker-03-tetris`](docker-03-tetris/) | conteneur interactif : `-it`, détacher, rattacher, cycle de vie | 30 min | avant le bloc 4 |
| [`docker-04-doom`](docker-04-doom/) | *bonus* — application graphique, plusieurs processus, données hors de l'image | 1 h | quand tu veux |
| [`docker-05-fraud-api`](docker-05-fraud-api/) | **le détecteur de fraude en boîte** : versions figées, contexte, deux étages, l'API qui répond de l'extérieur, une seule commande | 1 h 30 | après le bloc 4 |

La mission 05 est **l'aboutissement** : c'est le projet de la formation qu'on
emballe, pas un exemple. Elle rassemble ce que les quatre précédentes ont
appris séparément et se corrige sur sept points, comme un vrai livrable. Rien à
installer : le code de l'API et le modèle entraîné sont dans le dossier.

La mission 04 est facultative : elle n'apporte aucune notion dont le bloc 4 ait
besoin, et son image pèse 850 Mo — à construire avant la session plutôt que sur
le wifi de la salle.

Chaque `check.sh` demande un terminal POSIX : macOS, Linux, ou Git Bash / WSL
sous Windows.

Les corrigés sont dans [`solutions/`](solutions/) — un par mission, chacun
expliquant *pourquoi* la solution prend cette forme. Ils sont là pour après :
une réponse lue avant d'avoir cherché ne laisse aucune trace, et le `check.sh`
est un bien meilleur interlocuteur qu'un fichier qui a toujours raison.

---

# Standalone missions

Short exercises, independent from the course's running project. Work through
them alone, in order, checking your own work with each folder's `check.sh`.

| Mission | What it teaches | Time | When |
|---|---|---|---|
| [`docker-00-hello`](docker-00-hello/) | install Docker, run a first container | 20 min | before the training |
| [`docker-01-premier-conteneur`](docker-01-premier-conteneur/) | image vs container, `build`, `run`, port publishing | 45 min | before block 4 |
| [`docker-02-web-db`](docker-02-web-db/) | two services, networking, environment variables, volume | 1 h 30 | before block 4 |
| [`docker-03-tetris`](docker-03-tetris/) | interactive containers: `-it`, detach, reattach, lifecycle | 30 min | before block 4 |
| [`docker-04-doom`](docker-04-doom/) | *bonus* — a graphical app, several processes, data kept outside the image | 1 h | whenever you like |
| [`docker-05-fraud-api`](docker-05-fraud-api/) | **the fraud detector, boxed up**: pinned versions, build context, two stages, the API answering from outside, one single command | 1 h 30 | after block 4 |

Mission 05 is the **culmination**: it boxes up the course's own project, not a
sample. It brings together what the four previous ones taught separately, and
marks itself on seven points, like a real deliverable. Nothing to install: the
API's code and the trained model are in the folder.

Mission 04 is optional: it teaches nothing block 4 depends on, and its image
weighs 850 MB — build it before the session rather than on the classroom wifi.

Every `check.sh` needs a POSIX shell: macOS, Linux, or Git Bash / WSL on Windows.

The solutions live in [`solutions/`](solutions/) — one per mission, each
explaining *why* the answer takes the shape it does. They are meant for
afterwards: an answer read before you have searched leaves nothing behind, and
`check.sh` makes a far better interlocutor than a file that is always right.
