#!/usr/bin/env bash
# Apporte ici le point de départ de la mission : le détecteur de fraude tel
# qu'il sort du bloc 3. On ne te retire rien — c'est le sujet qui commence.
#
# Usage : ./preparer.sh
set -uo pipefail

VERT=$'\033[32m'; ROUGE=$'\033[31m'; GRIS=$'\033[90m'; RAZ=$'\033[0m'
ICI="$(cd "$(dirname "$0")" && pwd)"
SOURCE="$(cd "$ICI/../../bloc-3" 2>/dev/null && pwd)"

if [ -z "$SOURCE" ]; then
  printf "%s❌%s bloc-3 est introuvable : ce script doit rester dans bloc-4/exercice/.\n" "$ROUGE" "$RAZ"
  exit 2
fi

# Le modèle n'est pas versionné : il se fabrique. Sans lui, l'image construit
# mais démarre sans savoir prédire — et le critère 03 tombe sans dire pourquoi.
if [ ! -f "$SOURCE/models/model.pkl" ]; then
  printf "%s❌%s le modèle du bloc 3 n'est pas entraîné.\n" "$ROUGE" "$RAZ"
  printf "%s   Lance d'abord, depuis la racine du dépôt :  ./setup.sh bloc-3%s\n" "$GRIS" "$RAZ"
  exit 2
fi

printf "%s== le code de l'API, le modèle et les tests ==%s\n" "$GRIS" "$RAZ"
for element in src tests models; do
  if [ -e "$SOURCE/$element" ]; then
    rm -rf "${ICI:?}/$element"
    cp -R "$SOURCE/$element" "$ICI/$element"
    printf "%s✅%s %s\n" "$VERT" "$RAZ" "$element/"
  fi
done

# Ce dossier existe pour que le service ait où écrire, et pour que le critère
# 05 ait quelque chose à faire survivre.
mkdir -p "$ICI/data"

printf "\n%sPrêt. Ce que tu dois écrire, personne n'y a touché :%s\n" "$GRIS" "$RAZ"
printf "   Dockerfile · .dockerignore · docker-compose.yml · requirements.txt\n"
printf "\n%sL'énoncé est dans ENONCE.md. Tu vérifies seul avec ./check.sh%s\n" "$GRIS" "$RAZ"
