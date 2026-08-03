#!/usr/bin/env bash
# Mission 03 — le conteneur qui te répond.
set -uo pipefail

VERT=$'\033[32m'; ROUGE=$'\033[31m'; GRIS=$'\033[90m'; RAZ=$'\033[0m'
ECHECS=0

titre() { printf '\n%s%s%s\n' "$GRIS" "$1" "$RAZ"; }
ok()    { printf '%s✅%s %s\n' "$VERT" "$RAZ" "$1"; }
ko()    { printf '%s❌%s %s\n' "$ROUGE" "$RAZ" "$1"; ECHECS=$((ECHECS + 1)); }

# Le moteur Docker répond-il ? Sans ce contrôle, chaque `docker inspect` échoue
# pour la même raison, et le script conclut « image introuvable » — un diagnostic
# faux, qui envoie reconstruire une image déjà présente.
moteur_pret() {
  if ! command -v docker >/dev/null 2>&1; then
    printf "\n%s❌%s la commande docker est introuvable sur ce poste.\n" "$ROUGE" "$RAZ"
    printf "%s   C'est la mission 00 qui installe Docker : commence par elle.%s\n" "$GRIS" "$RAZ"
    return 1
  fi
  if ! docker version --format '{{.Server.Version}}' >/dev/null 2>&1; then
    printf "\n%s❌%s docker est installé, mais son moteur ne répond pas.\n" "$ROUGE" "$RAZ"
    printf "%s   Démarre Docker Desktop (ou colima start), attends qu'il soit prêt, puis relance.%s\n" "$GRIS" "$RAZ"
    return 1
  fi
  return 0
}
moteur_pret || exit 2

# Identifiants des conteneurs EN COURS issus d'une image donnée.
tournent() { docker ps --filter "ancestor=$1" --quiet 2>/dev/null; }

# État d'un conteneur nommé : running, exited, ou vide s'il n'existe pas.
etat() { docker inspect -f '{{.State.Status}}' "$1" 2>/dev/null; }

etape_1() {
  titre "Étape 1 — un conteneur sans terminal, puis avec"
  if docker image inspect debian:bookworm-slim >/dev/null 2>&1; then
    ok "l'image debian:bookworm-slim est là — tu as bien lancé les deux commandes"
  else
    ko "l'image debian:bookworm-slim n'a jamais été tirée : l'étape 1 n'a pas été jouée"
  fi
  printf '%s   le reste de cette étape se vérifie avec tes yeux, pas avec un script :%s\n' "$GRIS" "$RAZ"
  printf '%s   sans -it, bash rend la main aussitôt ; avec -it, tu entres dedans.%s\n' "$GRIS" "$RAZ"
}

etape_2() {
  titre "Étape 2 — ton image contient le jeu, et sait le trouver"
  if docker image inspect tetris:1.0 >/dev/null 2>&1; then
    ok "l'image tetris:1.0 existe"
  else
    ko "l'image tetris:1.0 est introuvable — le build a-t-il abouti ?"
    return
  fi
  if docker run --rm tetris:1.0 sh -c 'command -v vitetris' >/dev/null 2>&1; then
    ok "vitetris est résolvable dans le PATH de l'image"
  else
    ko "vitetris est installé mais hors du PATH : c'est le deuxième TODO du Dockerfile"
  fi
  local cmd; cmd="$(docker image inspect -f '{{json .Config.Cmd}}' tetris:1.0 2>/dev/null)"
  if printf '%s' "$cmd" | grep -q 'vitetris'; then
    ok "l'image démarre bien le jeu (CMD : $cmd)"
  else
    ko "le CMD de l'image ne lance pas vitetris — troisième TODO du Dockerfile"
  fi
}

etape_3() {
  titre "Étape 3 — le jeu tourne, et il t'écoute"
  local ids id tty stdin trouve=0
  ids="$(tournent tetris:1.0)"
  if [ -z "$ids" ]; then
    ko "aucun conteneur issu de tetris:1.0 ne tourne — lance le jeu, puis reviens ici depuis un SECOND terminal"
    return
  fi
  ok "un conteneur issu de tetris:1.0 est en cours d'exécution"
  for id in $ids; do
    tty="$(docker inspect -f '{{.Config.Tty}}' "$id" 2>/dev/null)"
    stdin="$(docker inspect -f '{{.Config.OpenStdin}}' "$id" 2>/dev/null)"
    [ "$tty" = "true" ] && [ "$stdin" = "true" ] && trouve=1
  done
  if [ "$trouve" -eq 1 ]; then
    ok "il a été lancé avec -i ET -t : tes touches lui parviennent"
  else
    ko "il tourne sans -it (Tty=$tty, OpenStdin=$stdin) — c'est la partie que tu regardes sans la jouer"
  fi
}

etape_4() {
  titre "Étape 4 — détaché, arrêté, puis vraiment supprimé"
  case "$(etat partie)" in
    running)
      ko "le conteneur 'partie' tourne encore : tu es à mi-chemin — docker stop partie, puis docker rm partie"
      ;;
    exited|created)
      ko "'partie' est arrêté mais pas supprimé — c'est exactement la leçon de l'étape : docker rm partie"
      ;;
    "")
      ok "le conteneur 'partie' n'existe plus : arrêté ET supprimé"
      ;;
    *)
      ko "'partie' est dans un état inattendu : $(etat partie)"
      ;;
  esac
}

# « all » ne joue pas l'étape 3. Elle exige qu'un conteneur tourne, quand
# l'étape 4 se termine par la suppression du sien : les enchaîner ferait
# échouer l'une des deux à coup sûr, et l'apprenant croirait avoir cassé
# quelque chose. Même raison qu'en mission 01. Ne pas « corriger ».
CIBLE="${1:-all}"
case "$CIBLE" in
  1) etape_1 ;;
  2) etape_2 ;;
  3) etape_3 ;;
  4) etape_4 ;;
  all) etape_1; etape_2; etape_4 ;;
  *) echo "usage: ./check.sh [1|2|3|4|all]"; exit 2 ;;
esac

printf '\n'
if [ "$ECHECS" -eq 0 ]; then
  printf '%s✅ tout est vert.%s\n' "$VERT" "$RAZ"
  exit 0
fi
printf '%s❌ %d point(s) à reprendre.%s\n' "$ROUGE" "$ECHECS" "$RAZ"
exit 1
