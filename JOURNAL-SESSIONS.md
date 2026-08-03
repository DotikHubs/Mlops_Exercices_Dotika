# Journal des sessions — Exercices MLOps (Dotika)

> **À lire en début de chaque session** (référencé depuis `CLAUDE.md`).
> Dernière mise à jour : **2026-08-03**.

## État courant

Le dépôt est public et à jour sur `main`. Les cinq missions Docker ont leur
énoncé, leur `check.sh` et leur corrigé. Les huit blocs portent l'état final du
fil rouge, vérifié à l'exécution (voir le README racine, § 4).

**Chantier en cours** : donner aux blocs ce que les missions ont déjà — un
énoncé et un corrigé séparés. **Le bloc 4 (Docker) sert de pilote et est
fait** : `bloc-4/exercice/`. Les sept autres blocs restent à traiter, à la
convention éprouvée ici — à décider après une session en salle.

> **Décision de forme** : l'exercice est un **sous-dossier** du bloc. Le bloc
> lui-même ne bouge pas : il reste l'état fini et le filet de rattrapage que le
> README racine promet, et il devient le corrigé que l'énoncé désigne. Le code
> du point de départ n'est pas dupliqué — `preparer.sh` l'apporte du bloc
> précédent, deux copies divergeant au premier correctif.

---

## 2026-08-03 — Les corrigés au complet, et un `check.sh` qui ne ment plus

### Les corrigés des cinq missions sont publiés

`missions/solutions/` (commit `ad663d3`, poussé sur `main`). Un dossier par
mission, un `CORRIGE.md` bilingue qui explique *pourquoi* la solution prend
cette forme, et les fichiers que l'apprenant devait écrire.

Les corrigés 03 (Tetris) et 04 (Doom) manquaient et ont été écrits. Les 01 et
02 existaient déjà, en **deux copies locales** — une branche `missions-solutions`
et un dépôt séparé `~/Documents/Mlops_Missions_Solutions`, sans remote. Les deux
ont été supprimées après vérification fichier par fichier ; sauvegarde dans
`~/.claude/backups/missions-corriges-2026-08-03/` (bundle git + archive).

⚠ La branche `missions-solutions` avait divergé **avant** l'écriture des missions
03 et 04 : la merger aurait supprimé ces deux missions. C'est pourquoi elle a été
supprimée plutôt que rebasée.

> **Décision** : les corrigés vivent désormais dans le dépôt public, visibles
> immédiatement. Le `missions/README.md` promettait « publiés séparément, après
> la session » — la phrase a été réécrite pour renvoyer vers `solutions/`.

### Une affirmation technique fausse, corrigée par la mesure

Le corrigé 03 soutenait d'abord que la forme JSON du `CMD` suffisait à rendre
`docker stop` immédiat. **Faux, et mesuré comme tel** : sur `tetris:1.0`, les
deux formes mettent dix secondes. Deux mécanismes se superposent —

1. la forme shell interpose `sh`, qui garde le PID 1 et ne transmet pas le
   `SIGTERM` (mesuré : le script obtient le PID 7, `stop` en 10 s contre 1 s) ;
2. le noyau **n'applique pas les actions par défaut des signaux au PID 1** : un
   programme sans gestionnaire explicite ignore `SIGTERM` même en forme exec
   (mesuré : `sleep` en `CMD ["sleep","300"]` met aussi dix secondes).

`vitetris` et `sleep` tombent dans le second cas, `websockify` non — d'où
l'arrêt immédiat de Doom. Le corrigé distingue maintenant les deux, chiffres et
date à l'appui.

> **Leçon** : une affirmation technique dans un corrigé se construit en la
> testant, pas en la déduisant. Le contre-exemple était à une commande.

### Le `check.sh` distinguait mal la panne de l'erreur

Commit `6f50526`. Moteur Docker arrêté, le script annonçait « l'image
tetris:1.0 est introuvable — le build a-t-il abouti ? » : l'apprenant
reconstruisait une image qu'il possédait déjà. Les missions 01 à 04 ont
désormais un garde-fou `moteur_pret` et sortent en **code 2**.

La mission 00 avait son piège propre : `docker --version` ne prouve que le
**client**, il répond moteur éteint. Son étape 1 interroge maintenant le
serveur et sépare les deux échecs.

⚠ Piège d'environnement rencontré en vérifiant : le store **containerd** de
Docker Desktop peut rendre `docker image inspect nom:tag` temporairement
introuvable juste après une suppression d'image, alors que `docker image ls` la
liste. C'est transitoire — ne pas conclure à un bug du script.

### Le bloc 4 a enfin un exercice (pilote)

`bloc-4/exercice/` — les quatre livrables troués, l'énoncé bilingue, les quatre
TP du cours, et un `check.sh` sur les **neuf critères d'acceptation** que le
deck posait déjà en vrai/faux sans que rien ne les vérifie.

⚠ Le cours Docker compte **quatre TP (0 à 3) plus la mission**, pas douze labs.
Les « douze labs » viennent de `bloc-4.html`, la page du **site**, antérieure à
la refonte du deck en dix parties. Ne pas se fier à cette page.

Trois défauts trouvés **en jouant l'exercice avec la vraie solution**, jamais
en le relisant :

1. **`docker image inspect .Size` ment** quand le store containerd est actif :
   162 Mo pour une image que `docker images` mesure à 758. Le plafond de 900 Mo
   du critère 09 aurait laissé passer quatre gigaoctets.
2. Le `--host 0.0.0.0` de mlflow était compté comme une adresse IP en dur : le
   critère 04 échouait sur une solution juste.
3. **Sur macOS, AirPlay tient le port 5000**, celui de mlflow — `docker compose
   up` s'arrête sur `address already in use` et le critère 01 tombe sans faute
   de l'apprenant. Le cours connaissait ce piège, pas ce dépôt. Il est
   désormais dans l'énoncé **et** dans `bloc-4/README.md`.

> **Leçon** : un vérificateur se teste dans les deux sens. Vert sur la vraie
> solution, rouge et utile sur un exercice vide. Les trois défauts ci-dessus
> étaient invisibles à la relecture.

---

## Décisions permanentes

- **Une mission se fait en un seul bloc de temps**, et n'est prescrite qu'une
  fois toutes ses notions vues. Vérifié le 2026-08-03 : les cinq missions sont
  conformes. Les mentions multiples de Tetris dans le deck sont des **notes de
  présentateur** (invisibles pour l'apprenant), pas des prescriptions.
- **Doom (mission 04) est un bonus**, pour les plus avancés, hors session.
- **Ne jamais renommer un dossier de bloc ou de mission** — voir `CLAUDE.md`,
  section « Ce dépôt a un jumeau » : le cours y pointe par des URL en dur.
- **Les fichiers fournis ne sont pas repris dans les corrigés** (`app.py`,
  `start.sh`, `db/init.sql`) : les `Dockerfile` des corrigés se construisent
  depuis le dossier de leur mission.

## Pièges de méthode, éprouvés ici

1. **Ce dépôt ne se comprend pas seul.** Trois propositions ont été faites
   ce jour — renommer `bloc-4` en `bloc-3-docker`, publier une « nouvelle
   génération » de decks, corriger une numérotation « décalée » — que le
   `CLAUDE.md` du dépôt de cours **interdit explicitement**. Aucune n'aurait
   été formulée en l'ayant lu d'abord. D'où le pointeur en tête du `CLAUDE.md`.
2. **Un README de 378 lignes se lit avant d'être jugé.** Le `bloc-4/README.md`
   a été déclaré dépourvu de pas-à-pas sur la seule absence de `TODO` et de
   `check.sh`. C'est vrai, mais il remplit un autre rôle — référence et
   vérification — et le dire sans l'avoir ouvert était de la devinette.
3. **Le sandbox du shell fausse les diagnostics Docker.** Un `check.sh` lancé
   sans accès au démon annonce des images absentes qui existent. Vérifier
   l'accès à Docker avant de conclure quoi que ce soit sur l'état de la machine.
