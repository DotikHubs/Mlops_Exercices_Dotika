# Journal des sessions — Exercices MLOps (Dotika)

> **À lire en début de chaque session** (référencé depuis `CLAUDE.md`).
> Dernière mise à jour : **2026-08-03**.

## État courant

Le dépôt est public et à jour sur `main`. Les cinq missions Docker ont leur
énoncé, leur `check.sh` et leur corrigé. Les huit blocs portent l'état final du
fil rouge, vérifié à l'exécution (voir le README racine, § 4).

**Chantier ouvert, non commencé** : donner aux blocs ce que les missions ont
déjà — un énoncé et un corrigé séparés. Aujourd'hui un bloc livre le résultat
fini ; l'apprenant qui suit le pas-à-pas du deck a la réponse sous les yeux.
C'est le seul manque de fond identifié.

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
