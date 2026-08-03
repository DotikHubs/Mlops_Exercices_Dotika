# Corrigés des missions

Un dossier par mission. Chacun contient les fichiers que l'apprenant devait
écrire, et un `CORRIGE.md` qui explique **pourquoi** ils prennent cette forme —
la solution seule n'apprend rien.

| Corrigé | Ce qu'il reprend |
|---|---|
| [`docker-01-premier-conteneur`](docker-01-premier-conteneur/) | le `Dockerfile`, le choix d'`alpine`, le contexte de construction |
| [`docker-02-web-db`](docker-02-web-db/) | le `compose.yml` et le `Dockerfile` web, l'ordre des couches, les deux sortes de montages |
| [`docker-03-tetris`](docker-03-tetris/) | le `Dockerfile`, le `PATH` qui ne s'écrase pas, la forme du `CMD` et le processus n° 1 |
| [`docker-04-doom`](docker-04-doom/) | le `Dockerfile`, les six paquets, `exec` et le processus n° 1, le moteur séparé de ses données |

La mission 00 n'a pas de corrigé : elle ne demande aucun fichier, seulement
d'installer Docker et de lancer un conteneur.

Les fichiers **fournis** dans les missions — `app.py`, `db/init.sql`,
`start.sh`, `site/index.html` — ne sont pas repris ici. Les `Dockerfile` de ces
corrigés se construisent donc depuis le dossier de leur mission, qui les
contient.

Ces corrigés s'ouvrent après la session. Les consulter avant, c'est se priver de
l'exercice.

---

# Mission solutions

One folder per mission. Each holds the files the learner was asked to write,
plus a `CORRIGE.md` explaining **why** they take this shape — a solution on its
own teaches nothing.

| Solution | What it covers |
|---|---|
| [`docker-01-premier-conteneur`](docker-01-premier-conteneur/) | the `Dockerfile`, the `alpine` choice, the build context |
| [`docker-02-web-db`](docker-02-web-db/) | the `compose.yml` and the web `Dockerfile`, layer ordering, the two kinds of mounts |
| [`docker-03-tetris`](docker-03-tetris/) | the `Dockerfile`, the `PATH` you must not overwrite, the `CMD` form and process number 1 |
| [`docker-04-doom`](docker-04-doom/) | the `Dockerfile`, the six packages, `exec` and process number 1, the engine kept apart from its data |

Mission 00 has no solution: it asks for no file at all, only for Docker to be
installed and a container to be run.

The files **provided** with the missions — `app.py`, `db/init.sql`,
`start.sh`, `site/index.html` — are not reproduced here. These solutions'
`Dockerfile`s therefore build from their own mission folder, which holds them.

These solutions open after the session. Reading them earlier means skipping the
exercise.
