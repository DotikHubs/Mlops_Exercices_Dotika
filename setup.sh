#!/usr/bin/env bash
# Prépare un bloc pour exécution : venv, dépendances, données, modèle.
# Usage : ./setup.sh bloc-3
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"

BLOC="${1:-}"
if [[ -z "$BLOC" || ! -d "$ROOT/$BLOC" ]]; then
  echo "usage: ./setup.sh <bloc-1|bloc-2|...|bloc-8|bloc-bonus>" >&2
  exit 1
fi

if ! command -v python3.11 >/dev/null 2>&1; then
  echo "python3.11 introuvable dans le PATH." >&2
  echo "installez-le (voir le README, section Prérequis), puis relancez ce script." >&2
  exit 1
fi

cd "$ROOT/$BLOC"

echo "== venv (python3.11) =="
python3.11 -m venv .venv
# shellcheck disable=SC1091
source .venv/bin/activate
python -m pip install --quiet --upgrade pip

if [[ -f requirements.txt ]]; then
  echo "== dépendances =="
  pip install --quiet -r requirements.txt
fi

if [[ -f ../data/sample.csv && ! -f data/creditcard.csv ]]; then
  # Le code du cours lit data/creditcard.csv EN DUR (DATA_PATH est une
  # constante, le bloc 2 insiste : elle n'est jamais redéfinie). On ne
  # touche pas au code : c'est l'échantillon qui prend la place du fichier.
  # Un vrai creditcard.csv déjà présent n'est jamais écrasé.
  echo "== données (échantillon, sous le nom attendu par le code) =="
  mkdir -p data
  cp ../data/sample.csv data/creditcard.csv
fi

if [[ -f src/train/train.py ]]; then
  echo "== modèle =="
  python -m src.train.train
fi

echo
echo "prêt. active le venv avec :  source $ROOT/$BLOC/.venv/bin/activate"
