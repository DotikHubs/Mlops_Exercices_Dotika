#!/usr/bin/env bash
# Mission 01 — ton premier conteneur.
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

# Nombre de conteneurs EN COURS issus d'une image donnée.
tournent() { docker ps --filter "ancestor=$1" --quiet 2>/dev/null | wc -l | tr -d ' '; }

etape_1() {
  titre "Étape 1 — un conteneur nginx tourne et répond"
  if [ "$(tournent nginx:alpine)" -ge 1 ]; then
    ok "un conteneur issu de nginx:alpine est en cours d'exécution"
  else
    ko "aucun conteneur nginx:alpine ne tourne — vérifie docker ps"
  fi
  if curl -fs -m 5 localhost:8080 >/dev/null 2>&1; then
    ok "localhost:8080 répond"
  else
    ko "rien ne répond sur localhost:8080 — le port est-il publié ?"
  fi
}

etape_2() {
  titre "Étape 2 — le conteneur est mort, l'image a survécu"
  if [ "$(tournent nginx:alpine)" -eq 0 ]; then
    ok "plus aucun conteneur nginx:alpine ne tourne"
  else
    ko "un conteneur nginx:alpine tourne encore — l'étape demande de l'arrêter"
  fi
  if docker image inspect nginx:alpine >/dev/null 2>&1; then
    ok "l'image nginx:alpine est toujours présente"
  else
    ko "l'image nginx:alpine a disparu : tu as supprimé l'image, pas le conteneur"
  fi
}

etape_3() {
  titre "Étape 3 — ta propre image sert ta propre page"
  if docker image inspect ma-page:1.0 >/dev/null 2>&1; then
    ok "l'image ma-page:1.0 existe"
  else
    ko "l'image ma-page:1.0 est introuvable — le build a-t-il abouti ?"
    return
  fi
  if [ "$(tournent ma-page:1.0)" -ge 1 ]; then
    ok "un conteneur issu de ma-page:1.0 tourne"
  else
    ko "l'image existe mais aucun conteneur n'en est issu"
  fi
  if curl -fs -m 5 localhost:8080 2>/dev/null | grep -q 'data-page="mission-01"'; then
    ok "localhost:8080 sert bien ta page"
  else
    ko "localhost:8080 ne sert pas ta page : c'est la page d'accueil de nginx qui s'affiche"
  fi
}

etape_4() {
  titre "Étape 4 — deux conteneurs, une seule image"
  local n; n="$(tournent ma-page:1.0)"
  if [ "$n" -ge 2 ]; then
    ok "$n conteneurs issus de ma-page:1.0 tournent en même temps"
  else
    ko "$n conteneur(s) seulement — l'étape en demande deux, sur deux ports"
  fi
  if curl -fs -m 5 localhost:8081 2>/dev/null | grep -q 'data-page="mission-01"'; then
    ok "le second répond sur localhost:8081"
  else
    ko "rien ne sert ta page sur localhost:8081"
  fi
}

# « all » ne joue que les étapes 3 et 4. Les étapes 1 et 2 décrivent des états
# transitoires et contradictoires — l'étape 1 exige qu'un nginx tourne, l'étape 2
# exige qu'il ne tourne plus. Les enchaîner ferait échouer l'une des deux à coup
# sûr, et l'apprenant croirait avoir cassé quelque chose. Ne pas « corriger ».
CIBLE="${1:-all}"
case "$CIBLE" in
  1) etape_1 ;;
  2) etape_2 ;;
  3) etape_3 ;;
  4) etape_4 ;;
  all) etape_3; etape_4 ;;
  *) echo "usage: ./check.sh [1|2|3|4|all]"; exit 2 ;;
esac

printf '\n'
if [ "$ECHECS" -eq 0 ]; then
  printf '%s✅ tout est vert.%s\n' "$VERT" "$RAZ"
  exit 0
fi
printf '%s❌ %d point(s) à reprendre.%s\n' "$ROUGE" "$ECHECS" "$RAZ"
exit 1
