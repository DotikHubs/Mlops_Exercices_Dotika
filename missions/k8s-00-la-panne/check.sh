#!/usr/bin/env bash
# Dit si le canari sert vraiment du trafic. Il ne dit JAMAIS pourquoi il n'en
# sert pas : c'est toute la mission. Chaque test affiche ce qu'il a lu, pour que
# l'apprenant reparte du fait brut et pas d'un verdict.
set -uo pipefail

R=$'\e[31m'; G=$'\e[32m'; Y=$'\e[33m'; D=$'\e[2m'; N=$'\e[0m'
ok=0; ko=0
pass() { printf '  %sOK%s   %s\n' "$G" "$N" "$1"; ok=$((ok+1)); }
fail() { printf '  %sKO%s   %s\n' "$R" "$N" "$1"; ko=$((ko+1)); }
info() { printf '       %s%s%s\n' "$D" "$1" "$N"; }

command -v kubectl >/dev/null 2>&1 || { echo "kubectl introuvable."; exit 2; }
kubectl cluster-info >/dev/null 2>&1 || { echo "Aucun cluster joignable. Le cluster kind du bloc 6 est-il démarré ?"; exit 2; }

echo
echo "  Le canari sert-il du trafic ?"
echo

# ── 1. le pod du canari est Ready ───────────────────────────────────────────
POD=$(kubectl get pods -l app=fraud-api,track=canary \
        -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || true)
if [ -z "$POD" ]; then
  fail "aucun pod ne porte app=fraud-api,track=canary"
  info "le déploiement a-t-il été appliqué ?"
else
  PHASE=$(kubectl get pod "$POD" -o jsonpath='{.status.phase}' 2>/dev/null)
  READY=$(kubectl get pod "$POD" -o jsonpath='{.status.containerStatuses[0].ready}' 2>/dev/null)
  RS=$(kubectl get pod "$POD" -o jsonpath='{.status.containerStatuses[0].restartCount}' 2>/dev/null)
  if [ "$READY" = "true" ]; then
    pass "le pod du canari est Ready"
    info "$POD · phase $PHASE · $RS redémarrage(s)"
  else
    fail "le pod du canari n'est pas Ready"
    info "$POD · phase ${PHASE:-?} · ready=${READY:-?} · $RS redémarrage(s)"
    info "kubectl describe pod $POD  —  et regardez la fin, pas le début"
  fi
fi

# ── 2. il est dans les endpoints du Service ─────────────────────────────────
EP=$(kubectl get endpoints fraud-api -o jsonpath='{.subsets[*].addresses[*].targetRef.name}' 2>/dev/null || true)
NEP=$(printf '%s' "$EP" | wc -w | tr -d ' ')
if [ -z "$EP" ]; then
  fail "le Service fraud-api n'a aucun endpoint"
  info "sans endpoint, l'adresse stable ne mène nulle part"
elif [ -n "$POD" ] && printf '%s' "$EP" | grep -qw "$POD"; then
  pass "le canari est dans les endpoints du Service ($NEP au total)"
else
  fail "le canari n'est PAS dans les endpoints du Service"
  info "$NEP endpoint(s) : $EP"
  info "l'aimant du Service ne ramasse que ce qui est prêt"
fi

# ── 3. le stable n'a pas été cassé au passage ───────────────────────────────
STABLE=$(kubectl get deploy -l app=fraud-api -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.spec.replicas}{"\t"}{.status.readyReplicas}{"\n"}{end}' 2>/dev/null \
         | grep -v canary || true)
if [ -z "$STABLE" ]; then
  fail "aucun déploiement stable trouvé"
else
  BAD=0
  while IFS=$'\t' read -r name want got; do
    [ -z "$name" ] && continue
    got=${got:-0}
    if [ "$want" = "3" ] && [ "$got" = "3" ]; then
      info "$name · $got/$want prêts"
    else
      BAD=1; info "$name · ${got}/${want} prêts"
    fi
  done <<< "$STABLE"
  if [ "$BAD" = "0" ]; then pass "le déploiement stable a toujours ses trois réplicas"
  else fail "le déploiement stable n'est plus à 3/3"; fi
fi

echo
if [ "$ko" -eq 0 ]; then
  printf '  %sTrois sur trois. Le canari sert du trafic.%s\n' "$G" "$N"
  printf '  %sÉcrivez maintenant, en deux lignes : ce que l écran disait, et ce que le client vivait.%s\n\n' "$D" "$N"
  exit 0
else
  printf '  %s%d test(s) au rouge.%s Relisez ce que le cluster affiche — il l a déjà dit.\n\n' "$Y" "$ko" "$N"
  exit 1
fi
