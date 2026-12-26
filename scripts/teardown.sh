#!/usr/bin/env bash
set -euo pipefail
[[ $# == 2 ]] || { echo "Usage: $0 <aws|gcp> <dev|prod>"; exit 2; }
cloud=$1; stage=$2
case "$cloud/$stage" in aws/dev|aws/prod|gcp/dev|gcp/prod) ;; *) exit 2;; esac
dir="infra/environments/$cloud/$stage"
[[ -f "$dir/backend.hcl" && -f "$dir/terraform.tfvars" ]] || { echo "Missing scoped state configuration"; exit 1; }
[[ "${ALLOW_DESTROY:-}" == "$cloud/$stage" ]] || { echo "Refusing: set ALLOW_DESTROY=$cloud/$stage only after review"; exit 1; }
echo "First remove GitOps workloads, load balancers, persistent disks and registry images. State bootstrap is intentionally retained."
[[ "${WORKLOADS_REMOVED:-}" == yes ]] || exit 1
terraform -chdir="$dir" init -input=false -backend-config=backend.hcl
terraform -chdir="$dir" plan -destroy -out=destroy.tfplan
read -r -p "Type destroy-$cloud-$stage to apply reviewed destroy plan: " confirm
[[ "$confirm" == "destroy-$cloud-$stage" ]] || exit 1
terraform -chdir="$dir" apply destroy.tfplan
rm -f "$dir/destroy.tfplan"
