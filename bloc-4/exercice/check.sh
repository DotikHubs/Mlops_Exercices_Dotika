#!/usr/bin/env bash
# Bloc 4 — la mission : les neuf critères d'acceptation.
#
#   ./check.sh          les neuf critères (la pile doit être levée)
#   ./check.sh 1        TP 1 — construis et pèse
#   ./check.sh 2        TP 2 — la construction à deux étages
#   ./check.sh 3        TP 3 — le port et la persistance
set -uo pipefail

VERT=$'\033[32m'; ROUGE=$'\033[31m'; GRIS=$'\033[90m'; RAZ=$'\033[0m'
ECHECS=0

titre() { printf '\n%s%s%s\n' "$GRIS" "$1" "$RAZ"; }
ok()    { printf '%s✅%s %s\n' "$VERT" "$RAZ" "$1"; }
ko()    { printf '%s❌%s %s\n' "$ROUGE" "$RAZ" "$1"; ECHECS=$((ECHECS + 1)); }
info()  { printf '%s   %s%s\n' "$GRIS" "$1" "$RAZ"; }

# Le moteur répond-il ? Sans ce contrôle, chaque commande échoue pour la même
# raison et le script conclut « tu t'es trompé » — un diagnostic faux.
moteur_pret() {
  if ! command -v docker >/dev/null 2>&1; then
    printf "\n%s❌%s la commande docker est introuvable sur ce poste.\n" "$ROUGE" "$RAZ"
    return 1
  fi
  if ! docker version --format '{{.Server.Version}}' >/dev/null 2>&1; then
    printf "\n%s❌%s docker est installé, mais son moteur ne répond pas.\n" "$ROUGE" "$RAZ"
    printf "%s   Démarre Docker Desktop (ou colima start), attends qu'il soit prêt.%s\n" "$GRIS" "$RAZ"
    return 1
  fi
  return 0
}
moteur_pret || exit 2

cd "$(dirname "$0")" || exit 2

# Le conteneur du service api, quel que soit le nom que Compose lui a donné.
c_api() { docker compose ps -q api 2>/dev/null | head -1; }
# L'image réellement utilisée par ce conteneur.
img_api() { local c; c="$(c_api)"; [ -n "$c" ] && docker inspect -f '{{.Config.Image}}' "$c" 2>/dev/null; }

# La taille SUR DISQUE d'une image, en mégaoctets.
#
# ⚠ Ne pas remplacer par « docker image inspect -f {{.Size}} » : quand le store
#   containerd est actif (défaut de Docker Desktop récent), ce champ renvoie la
#   taille COMPRESSÉE — 162 Mo mesurés là où docker images en affiche 758 pour
#   la même image. Le critère 09 laisserait alors passer n'importe quoi.
#   On lit donc la valeur que le cours fait lire : celle de docker images.
taille_mo() {
  docker images --format '{{.Size}}' "$1" 2>/dev/null | head -1 | awk '
    /GB$/ { sub(/GB/,""); printf "%d", $0 * 1000; exit }
    /MB$/ { sub(/MB/,""); printf "%d", $0;        exit }
    /kB$/ { sub(/kB/,""); printf "%d", $0 / 1000; exit }
    { printf "0" }'
}

# Un fichier a-t-il encore ses trous ?
troue() { grep -q '___' "$1" 2>/dev/null; }

fichiers_ecrits() {
  local manque=0 f
  for f in Dockerfile .dockerignore docker-compose.yml requirements.txt; do
    if [ ! -f "$f" ]; then ko "$f n'existe pas"; manque=1
    elif troue "$f"; then ko "$f porte encore des ___ : il n'est pas terminé"; manque=1; fi
  done
  return $manque
}

# ── TP 1 ──────────────────────────────────────────────────────────────────────
tp_1() {
  titre "TP 1 — construis le détecteur, et pèse-le"
  if [ ! -f .dockerignore ] || troue .dockerignore; then
    ko ".dockerignore est absent ou incomplet — c'est le premier livrable du TP"
  else
    local absents="" motif
    for motif in 'data/' '.venv/' '.git' '.env' 'notebooks/'; do
      grep -qF "$motif" .dockerignore || absents="$absents $motif"
    done
    [ -z "$absents" ] && ok ".dockerignore écarte les cinq familles attendues" \
                      || ko ".dockerignore laisse passer :$absents"
    if grep -q '\*\*/__pycache__' .dockerignore; then
      ok "le Python précompilé est filtré à tous les niveaux (**/)"
    else
      ko "un __pycache__/ sans ** ne filtre que la racine : celui de src/ passe"
    fi
  fi
  local img; img="$(docker images -q --filter reference='*fraud*' | head -1)"
  if [ -n "$img" ]; then
    ok "une image du détecteur existe ($(docker images --format '{{.Repository}}:{{.Tag}} {{.Size}}' --filter reference='*fraud*' | head -1))"
  else
    ko "aucune image construite — docker build -t <nom>:<tag> ."
  fi
}

# ── TP 2 ──────────────────────────────────────────────────────────────────────
tp_2() {
  titre "TP 2 — la construction à deux étages"
  if [ ! -f Dockerfile ] || troue Dockerfile; then
    ko "le Dockerfile est absent ou porte encore des ___"
    return
  fi
  local n; n="$(grep -ci '^[[:space:]]*FROM' Dockerfile)"
  if [ "$n" -ge 2 ]; then
    ok "le Dockerfile a $n étages"
  else
    ko "un seul FROM : la construction est encore à un temps"
    return
  fi
  if grep -qi 'COPY --from=' Dockerfile; then
    ok "l'image finale récupère le résultat de l'atelier (COPY --from=)"
  else
    ko "aucun COPY --from= : les deux étages ne communiquent pas, le second réinstalle tout"
  fi
  if grep -qi 'prefix=/install' Dockerfile; then
    ok "les dépendances sont installées dans un dossier transportable"
  else
    info "pas de --prefix=/install : une autre voie marche aussi, vérifie la taille"
  fi
}

# ── TP 3 ──────────────────────────────────────────────────────────────────────
tp_3() {
  titre "TP 3 — le conteneur qui répond et qui se souvient"
  if [ ! -f docker-compose.yml ] || troue docker-compose.yml; then
    ko "docker-compose.yml est absent ou porte encore des ___"
    return
  fi
  grep -qE '^\s*ports:' docker-compose.yml \
    && ok "un port est publié" \
    || ko "aucun ports: — rien ne sortira du conteneur"
  if grep -qE '^\s*volumes:\s*$' docker-compose.yml && grep -q '/var/lib/postgresql/data' docker-compose.yml; then
    ok "quelque chose est monté sur le dossier de données de Postgres"
  else
    ko "rien n'est monté sur /var/lib/postgresql/data : les données mourront avec le conteneur"
  fi
  if grep -qE 'condition:\s*service_healthy' docker-compose.yml; then
    ok "l'api attend que la base soit vraiment prête, pas seulement démarrée"
  else
    ko "depends_on sans condition: service_healthy — l'api démarrera avant que Postgres accepte les connexions"
  fi
}

# ── les neuf critères ─────────────────────────────────────────────────────────
mission() {
  titre "Les livrables — quatre fichiers, pas un de plus"
  fichiers_ecrits && ok "les quatre fichiers sont écrits"
  for interdit in start.sh run.sh lancer.sh INSTALL.md; do
    [ -f "$interdit" ] && ko "$interdit existe : si tu as besoin d'expliquer comment lancer, c'est raté"
  done

  titre "Ça marche"
  local c; c="$(c_api)"
  if [ -z "$c" ]; then
    ko "01 · aucun service api ne tourne — lance : docker compose up -d --build"
    info "les critères 02 à 08 ont besoin de la pile levée"
    return
  fi
  local n_up; n_up="$(docker compose ps --status running --services 2>/dev/null | wc -l | tr -d ' ')"
  if [ "$n_up" -ge 3 ]; then
    ok "01 · une seule commande met les $n_up services debout"
  else
    ko "01 · $n_up service(s) seulement en marche, il en faut trois"
  fi

  local code; code="$(curl -s -o /dev/null -w '%{http_code}' -m 5 localhost:8000/health 2>/dev/null)"
  [ "$code" = "200" ] && ok "02 · /health répond 200" \
                      || ko "02 · /health répond '$code' au lieu de 200"

  local pred; pred="$(curl -s -m 5 -X POST localhost:8000/predict \
    -H 'Content-Type: application/json' \
    -d '{"time": 3600, "amount": 129.90, "v14": -8.31, "v12": -5.20}' 2>/dev/null)"
  if printf '%s' "$pred" | grep -q 'fraud_score'; then
    ok "03 · /predict renvoie une prédiction ($(printf '%s' "$pred" | head -c 60))"
  else
    ko "03 · /predict ne renvoie pas de prédiction — le modèle est-il dans l'image ?"
  fi

  # 0.0.0.0 et 127.0.0.1 ne désignent aucun service : le premier dit « écoute
  # sur toutes les interfaces » (le --host de mlflow), le second la boucle
  # locale. Les compter ferait échouer une solution juste.
  local ips
  ips="$(grep -oE '([0-9]{1,3}\.){3}[0-9]{1,3}' docker-compose.yml 2>/dev/null \
         | grep -vxE '0\.0\.0\.0|127\.0\.0\.1' | sort -u | tr '\n' ' ')"
  if [ -n "${ips// /}" ]; then
    ko "04 · adresse IP en dur dans docker-compose.yml ($ips) : elle changera à la prochaine recréation"
  else
    ok "04 · aucune adresse de service en dur : ils se joignent par leur nom"
  fi

  if docker volume ls --format '{{.Name}}' 2>/dev/null | grep -q .; then
    if grep -qE '^\s*volumes:\s*$' docker-compose.yml; then
      ok "05 · un volume nommé est déclaré (persistance testable : ./check.sh 5)"
    else
      ko "05 · aucune section volumes: de premier niveau — ce qui est monté n'est pas un volume nommé"
    fi
  fi

  titre "C'est propre"
  local qui; qui="$(docker compose exec -T api whoami 2>/dev/null | tr -d '\r\n')"
  if [ -n "$qui" ] && [ "$qui" != "root" ]; then
    ok "06 · le programme tourne en '$qui', pas en administrateur"
  elif [ "$qui" = "root" ]; then
    ko "06 · le programme tourne en root : qui sort du conteneur hérite de root"
  else
    ko "06 · impossible de lire l'utilisateur du conteneur"
  fi

  if docker compose logs --tail 5 api 2>/dev/null | grep -q .; then
    ok "07 · les journaux du service se lisent depuis l'extérieur"
  else
    ko "07 · docker compose logs api ne renvoie rien"
  fi

  local image; image="$(img_api)"
  if [ -n "$image" ]; then
    if docker history --no-trunc "$image" 2>/dev/null \
       | grep -qiE '(PASSWORD|SECRET|TOKEN|API_KEY)=[^ ]'; then
      ko "08 · un secret apparaît dans l'historique de l'image (docker history)"
    else
      ok "08 · aucun secret repéré dans l'historique de l'image"
    fi
    local mo; mo="$(taille_mo "$image")"
    if [ -n "$mo" ] && [ "$mo" -gt 0 ] 2>/dev/null; then
      if [ "$mo" -lt 900 ]; then
        ok "09 · l'image pèse $mo Mo, sous le plafond de 900"
      else
        ko "09 · l'image pèse $mo Mo, au-dessus du plafond de 900 — repasse le TP 2"
      fi
    else
      ko "09 · taille de l'image illisible"
    fi
  else
    ko "08 et 09 · image du service api introuvable"
  fi
}

# ── critère 05, la vraie épreuve : destructif, donc sur accord ────────────────
persistance() {
  titre "Critère 05 — les données survivent à la destruction"
  printf '\n%sCette vérification va DÉTRUIRE puis relancer ta pile (docker compose down, puis up).%s\n' "$GRIS" "$RAZ"
  printf 'Continuer ? [o/N] '
  read -r reponse
  case "$reponse" in o|O|y|Y) ;; *) printf "Interrompu, rien n'a été touché.\n"; return ;; esac

  local c; c="$(docker compose ps -q db 2>/dev/null | head -1)"
  [ -z "$c" ] && { ko "le service db ne tourne pas"; return; }
  docker exec "$c" psql -U dotika -d transactions -q -c \
    "create table if not exists temoin(id int); delete from temoin; insert into temoin values (1);" >/dev/null 2>&1
  docker compose down >/dev/null 2>&1
  docker compose up -d >/dev/null 2>&1
  local i
  for i in $(seq 1 30); do
    c="$(docker compose ps -q db 2>/dev/null | head -1)"
    [ -n "$c" ] && docker exec "$c" pg_isready -U dotika -q >/dev/null 2>&1 && break
    sleep 1
  done
  local n; n="$(docker exec "$c" psql -U dotika -d transactions -tAc \
    'select count(*) from temoin;' 2>/dev/null | tr -d '[:space:]')"
  if [ "$n" = "1" ]; then
    ok "05 · le témoin a survécu au down/up : la persistance tient"
    docker exec "$c" psql -U dotika -d transactions -q -c 'drop table temoin;' >/dev/null 2>&1
  else
    ko "05 · le témoin a disparu : ce qui est monté n'est pas un volume nommé"
  fi

  # Le down/up a pu échouer partiellement — un port occupé sur la machine
  # suffit. Le dire, plutôt que de laisser une pile à moitié debout.
  local revenus; revenus="$(docker compose ps --status running --services 2>/dev/null | wc -l | tr -d ' ')"
  if [ "$revenus" -lt 3 ]; then
    printf '\n'
    ko "la pile n'est pas complètement remontée : $revenus service(s) sur 3"
    info "un port de ta machine est probablement déjà pris — voir ENONCE.md, « le port 5000 »"
    info "relance à la main :  docker compose up -d"
  fi
}

CIBLE="${1:-all}"
case "$CIBLE" in
  1) tp_1 ;;
  2) tp_2 ;;
  3) tp_3 ;;
  5) persistance ;;
  all) mission ;;
  *) echo "usage: ./check.sh [1|2|3|5|all]"; exit 2 ;;
esac

printf '\n'
if [ "$ECHECS" -eq 0 ]; then
  printf '%s✅ tout est vert.%s\n' "$VERT" "$RAZ"
  exit 0
fi
printf '%s❌ %d point(s) à reprendre.%s\n' "$ROUGE" "$ECHECS" "$RAZ"
exit 1
