#!/usr/bin/env bash
# Explicit operator-only action; never called by CI.
set -euo pipefail
[[ $# == 2 ]] || { echo "Usage: $0 <kubectl-context> <aws-dev|aws-prod|gcp-dev|gcp-prod>"; exit 2; }
context=$1; cluster=$2
case "$cluster" in aws-dev|aws-prod|gcp-dev|gcp-prod) ;; *) exit 2;; esac
[[ "${ALLOW_LIVE_DEPLOY:-}" == yes ]] || { echo "Live deployment disabled; set ALLOW_LIVE_DEPLOY=yes only after approval"; exit 1; }
: "${ARGOCD_CHART_VERSION:?Set reviewed Argo CD Helm chart version}"
: "${ROLLOUTS_CHART_VERSION:?Set reviewed Rollouts Helm chart version}"
kubectl --context "$context" get nodes
helm repo add argo https://argoproj.github.io/argo-helm --force-update
helm upgrade --install argocd argo/argo-cd --version "$ARGOCD_CHART_VERSION" --namespace argocd --create-namespace --kube-context "$context" --wait --timeout 10m
helm upgrade --install argo-rollouts argo/argo-rollouts --version "$ROLLOUTS_CHART_VERSION" --namespace argo-rollouts --create-namespace --kube-context "$context" --wait --timeout 10m
kubectl --context "$context" apply -f "gitops/clusters/$cluster-root.yaml"
echo "Root application created. Manually sync monitoring and its children before demo; update image digest first."
