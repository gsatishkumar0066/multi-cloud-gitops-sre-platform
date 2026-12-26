#!/usr/bin/env bash
set -euo pipefail
[[ $# == 1 && "${ALLOW_DEV_CHAOS:-}" == yes ]] || { echo "Usage: ALLOW_DEV_CHAOS=yes $0 <explicit dev context>"; exit 2; }
context=$1
[[ "$context" == *dev* && "$context" != *prod* ]] || { echo "Refusing non-dev context"; exit 1; }
k=(kubectl --context "$context" -n demo)
# A Rollout can use multiple ReplicaSets. Only delete one Ready pod, require healthy surplus.
ready=$("${k[@]}" get pods -l app=gitops-demo -o json | python -c 'import sys,json; d=json.load(sys.stdin); print("\n".join(p["metadata"]["name"] for p in d["items"] if not p["metadata"].get("deletionTimestamp") and any(c["type"]=="Ready" and c["status"]=="True" for c in p["status"].get("conditions",[]))))')
mapfile -t pods <<<"$ready"
[[ ${#pods[@]} -ge 3 ]] || { echo "Need at least 3 ready pods"; exit 1; }
"${k[@]}" delete pod "${pods[0]}" --wait=true
"${k[@]}" argo rollouts status gitops-demo --timeout 5m
"${k[@]}" get pods -l app=gitops-demo
