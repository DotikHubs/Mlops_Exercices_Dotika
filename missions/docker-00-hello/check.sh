#!/usr/bin/env bash
# Mission 00 — vérification du poste.
set -uo pipefail

VERT=$'\033[32m'; ROUGE=$'\033[31m'; GRIS=$'\033[90m'; RAZ=$'\033[0m'
ECHECS=0

titre() { printf '\n%s%s%s\n' "$GRIS" "$1" "$RAZ"; }
ok()    { printf '%s✅%s %s\n' "$VERT" "$RAZ" "$1"; }
ko()    { printf '%s❌%s %s\n' "$ROUGE" "$RAZ" "$1"; ECHECS=$((ECHECS + 1)); }

etape_1() {
  titre "Étape 1 — Docker est installé"
  if ! command -v docker >/dev/null 2>&1; then
    ko "la commande docker est introuvable : l'installation n'a pas abouti, ou le terminal n'a pas été rouvert depuis"
    return
  fi
  ok "la commande docker répond : $(docker --version)"
  # docker --version ne prouve que le client : il répond même moteur éteint.
  # C est le serveur qu il faut interroger pour savoir si Docker travaille.
  if docker version --format '{{.Server.Version}}' >/dev/null 2>&1; then
    ok "le moteur tourne : serveur $(docker version --format '{{.Server.Version}}')"
  else
    ko "le client est là, mais le moteur ne répond pas : démarre Docker Desktop (ou colima start), attends qu'il soit prêt"
  fi
}

etape_2() {
  titre "Étape 2 — Compose est disponible"
  if docker compose version >/dev/null 2>&1; then
    ok "docker compose répond : $(docker compose version)"
  else
    ko "docker compose ne répond pas — la mission 02 en aura besoin"
  fi
}

etape_3() {
  titre "Étape 3 — hello-world a été exécuté"
  if docker image inspect hello-world >/dev/null 2>&1; then
    ok "l'image hello-world est présente sur la machine"
  else
    ko "l'image hello-world n'est pas là : la commande de l'étape 3 n'a pas abouti"
  fi
}

etape_4() {
  titre "Étape 4 — la trace du conteneur"
  if [ -n "$(docker ps -a --filter ancestor=hello-world --quiet 2>/dev/null)" ]; then
    ok "un conteneur issu de hello-world figure dans l'historique"
  else
    ko "aucun conteneur hello-world dans docker ps -a : il a peut-être été supprimé"
  fi
}

CIBLE="${1:-all}"
case "$CIBLE" in
  1) etape_1 ;;
  2) etape_2 ;;
  3) etape_3 ;;
  4) etape_4 ;;
  all) etape_1; etape_2; etape_3; etape_4 ;;
  *) echo "usage: ./check.sh [1|2|3|4|all]"; exit 2 ;;
esac

printf '\n'
if [ "$ECHECS" -eq 0 ]; then
  printf '%s✅ tout est vert.%s\n' "$VERT" "$RAZ"
  exit 0
fi
printf '%s❌ %d point(s) à reprendre.%s\n' "$ROUGE" "$ECHECS" "$RAZ"
exit 1
