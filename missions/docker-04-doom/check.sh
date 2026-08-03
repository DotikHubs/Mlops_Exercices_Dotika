#!/usr/bin/env bash
# Mission 04 — Doom dans un conteneur (bonus).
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

# Le premier conteneur EN COURS issu de l'image du jeu.
conteneur() { docker ps --filter "ancestor=doom:1.0" --quiet 2>/dev/null | head -1; }

# Taille d'un fichier en octets, portable macOS / Linux.
taille() { wc -c < "$1" 2>/dev/null | tr -d ' '; }

etape_2() {
  titre "Étape 2 — l'image contient le moteur et de quoi le diffuser"
  if docker image inspect doom:1.0 >/dev/null 2>&1; then
    ok "l'image doom:1.0 existe"
  else
    ko "l'image doom:1.0 est introuvable — le build a-t-il abouti ?"
    return
  fi
  if docker run --rm doom:1.0 sh -c 'command -v chocolate-doom' >/dev/null 2>&1; then
    ok "chocolate-doom est résolvable dans le PATH de l'image"
  else
    ko "chocolate-doom est hors du PATH : c'est le troisième TODO du Dockerfile"
  fi
  local manquants=""
  for prog in Xvfb x11vnc websockify; do
    docker run --rm doom:1.0 sh -c "command -v $prog" >/dev/null 2>&1 || manquants="$manquants $prog"
  done
  if [ -z "$manquants" ]; then
    ok "Xvfb, x11vnc et websockify sont installés"
  else
    ko "il manque des paquets dans le RUN :$manquants"
  fi
  if docker run --rm doom:1.0 sh -c 'test -e /usr/share/novnc/index.html' >/dev/null 2>&1; then
    ok "noVNC est en place, sa page d'accueil aussi"
  else
    ko "noVNC est absent, ou son index.html n'a pas été créé"
  fi
}

etape_3() {
  titre "Étape 3 — les données du jeu sont chez toi, pas dans l'image"
  if [ ! -f wads/freedoom1.wad ]; then
    ko "wads/freedoom1.wad est introuvable — le conteneur jetable de l'étape 3 doit le déposer ici"
    return
  fi
  if [ "$(taille wads/freedoom1.wad)" -gt 1000000 ]; then
    ok "wads/freedoom1.wad est là, et fait bien sa taille"
  else
    ko "wads/freedoom1.wad existe mais est presque vide — la copie a échoué"
  fi
  if [ -f wads/freedoom2.wad ]; then
    ok "wads/freedoom2.wad est là aussi : l'étape 5 pourra changer de jeu"
  else
    ko "wads/freedoom2.wad manque — la commande copie freedoom*.wad, les deux à la fois"
  fi
  if docker run --rm doom:1.0 sh -c 'ls /usr/share/games/doom/*.wad' >/dev/null 2>&1; then
    ko "l'image contient elle-même un WAD : elle ne devrait porter que le moteur"
  else
    ok "l'image ne contient aucun WAD : le moteur d'un côté, les données de l'autre"
  fi
}

etape_4() {
  titre "Étape 4 — le jeu tourne et s'affiche dans le navigateur"
  local c; c="$(conteneur)"
  if [ -z "$c" ]; then
    ko "aucun conteneur issu de doom:1.0 ne tourne — lance-le, puis reviens ici"
    return
  fi
  ok "un conteneur issu de doom:1.0 est en cours d'exécution"
  if curl -fs -m 5 localhost:6080/vnc.html >/dev/null 2>&1; then
    ok "noVNC répond sur localhost:6080"
  else
    ko "rien ne répond sur localhost:6080 — le port est-il publié par -p ?"
  fi
  if docker exec "$c" ps -eo comm= 2>/dev/null | grep -q chocolate-doom; then
    ok "chocolate-doom tourne bien dans le conteneur"
  else
    ko "le conteneur tourne mais le jeu, non — regarde docker logs"
  fi
  local monte; monte="$(docker inspect -f '{{range .Mounts}}{{.Destination}}:{{.RW}} {{end}}' "$c" 2>/dev/null)"
  case "$monte" in
    *"/wads:false"*) ok "le dossier wads est monté en lecture seule" ;;
    *"/wads:true"*)  ko "le volume /wads est monté en écriture — l'étape demande :ro" ;;
    *)               ko "aucun volume monté sur /wads (montages vus : ${monte:-aucun})" ;;
  esac
}

# « all » ne joue pas l'étape 4 : elle exige qu'un conteneur tourne, alors que
# la mission se termine en le supprimant. Les enchaîner ferait échouer l'une des
# deux à coup sûr. Même parti pris qu'en missions 01 et 03. Ne pas « corriger ».
CIBLE="${1:-all}"
case "$CIBLE" in
  2) etape_2 ;;
  3) etape_3 ;;
  4) etape_4 ;;
  all) etape_2; etape_3 ;;
  *) echo "usage: ./check.sh [2|3|4|all]"; exit 2 ;;
esac

printf '\n'
if [ "$ECHECS" -eq 0 ]; then
  printf '%s✅ tout est vert.%s\n' "$VERT" "$RAZ"
  exit 0
fi
printf '%s❌ %d point(s) à reprendre.%s\n' "$ROUGE" "$ECHECS" "$RAZ"
exit 1
