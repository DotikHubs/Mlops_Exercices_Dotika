#!/usr/bin/env bash
# Mission 02 — faire parler deux conteneurs.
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

page() { curl -fs -m 5 localhost:8080 2>/dev/null; }

# Le conteneur du service db, quel que soit le nom que Compose lui a donné.
conteneur_db() { docker compose ps -q db 2>/dev/null; }

# Attend que Postgres accepte les connexions. 30 s au plus.
attendre_db() {
  local c i; c="$(conteneur_db)"; [ -z "$c" ] && return 1
  for i in $(seq 1 30); do
    docker exec "$c" pg_isready -U catalogue -q >/dev/null 2>&1 && return 0
    sleep 1
  done
  return 1
}

etape_1() {
  titre "Étape 1 — le conteneur web tourne, seul"
  if [ ! -f web/requirements.txt ]; then
    ko "web/requirements.txt n'existe pas — l'étape 1 du README en donne les deux lignes"
    return
  fi
  if grep -q 'psycopg\[binary\]' web/requirements.txt; then
    ok "web/requirements.txt réclame bien le pilote précompilé"
  else
    ko "web/requirements.txt ne demande pas psycopg[binary] — sans les crochets, pip compile depuis les sources et l'image slim n'a pas de quoi"
  fi
  if docker image inspect catalogue-web >/dev/null 2>&1; then
    ok "l'image catalogue-web existe"
  else
    ko "l'image catalogue-web est introuvable — relis le nom exigé par le contrat"
    return
  fi
  local html; html="$(page)"
  if [ -z "$html" ]; then
    ko "rien ne répond sur localhost:8080 — le conteneur tourne-t-il, et le port est-il publié ?"
    return
  fi
  if printf '%s' "$html" | grep -q 'data-etat="db-injoignable"'; then
    ok "la page s'affiche et signale que la base est injoignable — c'est exactement ce qu'on attend ici"
  elif printf '%s' "$html" | grep -q 'data-etat="ok"'; then
    ok "la page s'affiche et voit déjà la base — tu es en avance"
  else
    ko "localhost:8080 répond, mais ce n'est pas la page du catalogue"
  fi
}

etape_2() {
  titre "Étape 2 — la base tourne et contient le catalogue"
  local c
  c="$(docker ps -q --filter ancestor=postgres:16 | head -n 1)"
  [ -z "$c" ] && c="$(conteneur_db)"
  if [ -z "$c" ]; then
    ko "aucun conteneur postgres:16 ne tourne"
    return
  fi
  ok "un conteneur postgres:16 tourne"
  local n
  n="$(docker exec "$c" psql -U catalogue -d catalogue -tAc \
       'select count(*) from livres;' 2>/dev/null | tr -d '[:space:]')"
  if [ "$n" = "12" ]; then
    ok "la table livres contient les 12 ouvrages"
  elif [ -z "$n" ]; then
    ko "impossible d'interroger la base : mauvais utilisateur, mauvaise base, ou init.sql non joué"
  else
    ko "la table livres contient $n ligne(s) au lieu de 12"
  fi
}

etape_3() {
  titre "Étape 3 — les deux services se parlent"
  if [ ! -f compose.yml ]; then
    ko "compose.yml est introuvable dans ce dossier"
    return
  fi
  if grep -Eq '([0-9]{1,3}\.){3}[0-9]{1,3}' compose.yml; then
    ko "compose.yml contient une adresse IP en dur : elle changera à la prochaine recréation du conteneur"
  fi
  if grep -q 'network_mode' compose.yml; then
    ko "compose.yml utilise network_mode : ce raccourci contourne précisément ce que l'étape enseigne"
  fi
  local etat_web etat_db
  etat_web="$(docker compose ps --status running --services 2>/dev/null | grep -cx web)"
  etat_db="$(docker compose ps --status running --services 2>/dev/null | grep -cx db)"
  if [ "$etat_web" = "1" ] && [ "$etat_db" = "1" ]; then
    ok "les services web et db sont en cours d'exécution"
  else
    ko "docker compose ps ne montre pas web ET db en cours d'exécution"
    return
  fi
  local html; html="$(page)"
  if printf '%s' "$html" | grep -q 'data-etat="ok"'; then
    ok "la page lit la base"
  else
    ko "le conteneur web répond, mais il ne voit pas la base"
    return
  fi
  local n; n="$(printf '%s' "$html" | grep -c '<tr><td>')"
  if [ "$n" -ge 12 ]; then
    ok "les $n ouvrages sont affichés"
  else
    ko "seulement $n ligne(s) affichée(s) : la base répond mais elle est incomplète"
  fi
}

etape_4() {
  titre "Étape 4 — les données survivent à un down/up"
  if [ ! -f compose.yml ]; then
    ko "compose.yml est introuvable dans ce dossier"
    return
  fi
  if grep -Eq '^[[:space:]]*volumes:' compose.yml && grep -q '/var/lib/postgresql/data' compose.yml; then
    ok "compose.yml monte quelque chose sur /var/lib/postgresql/data"
  else
    ko "rien n'est monté sur /var/lib/postgresql/data : les données vivent dans le conteneur"
    return
  fi

  printf '\n%sCette vérification va ARRÊTER puis RELANCER ta pile (docker compose down, puis up).%s\n' "$GRIS" "$RAZ"
  printf 'Continuer ? [o/N] '
  read -r reponse
  case "$reponse" in
    o|O|y|Y) ;;
    *) printf 'Vérification interrompue, rien n a été touché.\n'; return ;;
  esac

  attendre_db || { ko "la base ne répond pas, impossible de tester la persistance"; return; }
  docker exec "$(conteneur_db)" psql -U catalogue -d catalogue -q -c \
    "delete from livres where titre = 'Temoin persistance';" >/dev/null 2>&1
  docker exec "$(conteneur_db)" psql -U catalogue -d catalogue -q -c \
    "insert into livres (titre, auteur, annee) values ('Temoin persistance', 'check.sh', 2026);" \
    >/dev/null 2>&1

  docker compose down >/dev/null 2>&1
  docker compose up -d >/dev/null 2>&1
  attendre_db || { ko "la pile n'est pas remontée : relance-la à la main avant de réessayer"; return; }

  local n
  n="$(docker exec "$(conteneur_db)" psql -U catalogue -d catalogue -tAc \
       "select count(*) from livres where titre = 'Temoin persistance';" 2>/dev/null | tr -d '[:space:]')"
  if [ "$n" = "1" ]; then
    ok "le livre témoin a survécu au down/up : la persistance tient"
    docker exec "$(conteneur_db)" psql -U catalogue -d catalogue -q -c \
      "delete from livres where titre = 'Temoin persistance';" >/dev/null 2>&1
  else
    ko "le livre témoin a disparu : ce qui est monté n'est pas un volume nommé"
  fi
}

CIBLE="${1:-all}"
case "$CIBLE" in
  1) etape_1 ;;
  2) etape_2 ;;
  3) etape_3 ;;
  4) etape_4 ;;
  all) etape_2; etape_3; etape_4 ;;
  *) echo "usage: ./check.sh [1|2|3|4|all]"; exit 2 ;;
esac

printf '\n'
if [ "$ECHECS" -eq 0 ]; then
  printf '%s✅ tout est vert.%s\n' "$VERT" "$RAZ"
  exit 0
fi
printf '%s❌ %d point(s) à reprendre.%s\n' "$ROUGE" "$ECHECS" "$RAZ"
exit 1
