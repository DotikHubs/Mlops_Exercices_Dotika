# Mission 01 — corrigé

```dockerfile
FROM nginx:alpine

COPY site/index.html /usr/share/nginx/html/
```

## Pourquoi `nginx:alpine` et pas `nginx`

Les deux servent la même page. `nginx:alpine` occupe **92,8 Mo** sur le disque
là où `nginx:latest` en occupe **259 Mo** — mesuré le 2026-07-30 avec
`docker images`, sur macOS arm64, Docker 29.6.1. La variante Alpine part d'une
distribution minimale.

Sur une image qu'on télécharge à chaque déploiement, cette différence se paie à
chaque fois. Vérifie-la toi-même plutôt que de me croire :

```bash
docker pull nginx:latest
docker images | grep nginx
```

Les tailles bougent d'une version et d'une architecture à l'autre : celles
ci-dessus sont un ordre de grandeur daté, pas une constante.

## Pourquoi `site/index.html` et pas `index.html`

Le chemin source d'un `COPY` est relatif au **contexte de construction** — le
`.` de `docker build -t ma-page:1.0 .`, c'est-à-dire le dossier de la mission.
`index.html` est rangé dans `site/`, donc la source est `site/index.html`.

Le moteur Docker n'a aucun accès au reste de ta machine : un chemin absolu comme
`/Users/toi/…` échouerait. Cette limitation est délibérée — elle rend la
construction reproductible sur une autre machine.

## Pourquoi la barre oblique finale de la destination

`COPY source /usr/share/nginx/html/` avec la barre finale dépose le fichier
*dans* le dossier. Sans elle, Docker crée un fichier nommé `html` si le dossier
n'existe pas. Ici il existe, donc les deux formes fonctionnent — mais l'habitude
de la barre finale évite une classe entière de surprises.

---

# Mission 01 — solution

```dockerfile
FROM nginx:alpine

COPY site/index.html /usr/share/nginx/html/
```

## Why `nginx:alpine` and not `nginx`

Both serve the same page. `nginx:alpine` takes up **92.8 MB** on disk where
`nginx:latest` takes up **259 MB** — measured on 2026-07-30 with
`docker images`, on macOS arm64, Docker 29.6.1. The Alpine variant starts from
a minimal distribution.

On an image you download at every deployment, that difference is paid every
time. Check it yourself rather than take my word for it:

```bash
docker pull nginx:latest
docker images | grep nginx
```

Sizes shift from one version and one architecture to the next: the ones above
are a dated order of magnitude, not a constant.

## Why `site/index.html` and not `index.html`

A `COPY` source path is relative to the **build context** — the `.` in
`docker build -t ma-page:1.0 .`, that is, the mission folder. `index.html`
lives in `site/`, so the source is `site/index.html`.

The Docker engine has no access to the rest of your machine: an absolute path
such as `/Users/you/…` would fail. That limitation is deliberate — it is what
makes the build reproducible on another machine.

## Why the trailing slash on the destination

`COPY source /usr/share/nginx/html/` with the trailing slash drops the file
*inside* the folder. Without it, Docker creates a file named `html` if the
folder does not exist. Here it does exist, so both forms work — but the habit
of the trailing slash avoids an entire class of surprises.
