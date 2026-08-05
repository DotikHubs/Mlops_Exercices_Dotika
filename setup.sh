#!/usr/bin/env bash
# Prepares one block for execution: venv, dependencies, data, model.
# Usage: ./setup.sh bloc-3
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"

BLOC="${1:-}"
if [[ -z "$BLOC" || ! -d "$ROOT/$BLOC" ]]; then
  echo "usage: ./setup.sh <bloc1_2|bloc-3|...|bloc-8|bloc-bonus>" >&2
  exit 1
fi

if ! command -v python3.11 >/dev/null 2>&1; then
  echo "python3.11 not found in PATH / introuvable dans le PATH." >&2
  echo "install it (see the README, Prerequisites) then run this script again." >&2
  echo "installez-le (voir le README, section Prerequis), puis relancez ce script." >&2
  exit 1
fi

cd "$ROOT/$BLOC"

echo "== venv (python3.11) =="
python3.11 -m venv .venv
# shellcheck disable=SC1091
source .venv/bin/activate
python -m pip install --quiet --upgrade pip

if [[ -f requirements.txt ]]; then
  echo "== dependencies =="
  pip install --quiet -r requirements.txt
fi

if [[ -f ../data/sample.csv && ! -f data/creditcard.csv ]]; then
  # The course code reads data/creditcard.csv HARD-CODED (DATA_PATH is a
  # constant, and block 2 insists it is never redefined). We leave the code
  # alone: the sample takes the place of the expected file instead.
  # A real creditcard.csv already present is never overwritten.
  echo "== data (sample, under the name the code expects) =="

  mkdir -p data
  cp ../data/sample.csv data/creditcard.csv
fi

if [[ -f src/train/train.py ]]; then
  echo "== model =="
  python -m src.train.train
elif [[ -f train.py ]]; then
  # bloc1_2 keeps train.py at the block's root rather than under src/train/:
  # it is the shortest form of the thread project, before the package layout.
  echo "== model =="
  python train.py
fi

echo
echo "ready / pret. activate the venv:  source $ROOT/$BLOC/.venv/bin/activate"
