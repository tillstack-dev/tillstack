#!/usr/bin/env bash
# Removes everything that costs money by the hour: LoadBalancer services, then the
# workload layer, then the platform layer. Never touches foundation or dns.
set -euo pipefail
# shellcheck source=scripts/lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

use_subscription
if ! state_exists; then
  log "No state storage, so nothing has been built. Nothing to do."
  exit 0
fi

# Load balancers made by Kubernetes are not in Terraform state. If the cluster goes
# first, they are left behind and keep costing money.
found="$(az aks list --query "[?name=='$CLUSTER_NAME'].name" -o tsv)"
if [ -n "$found" ]; then
  KUBECONFIG="$(mktemp)"
  export KUBECONFIG
  trap 'rm -f "$KUBECONFIG"' EXIT
  az aks get-credentials --resource-group "$CLUSTER_RG" --name "$CLUSTER_NAME" \
    --file "$KUBECONFIG" --only-show-errors
  services="$(kubectl get services --all-namespaces -o json |
    jq -r '.items[] | select(.spec.type == "LoadBalancer") | "\(.metadata.namespace) \(.metadata.name)"')"
  while read -r namespace name; do
    [ -n "$name" ] || continue
    log "Deleting LoadBalancer service $namespace/$name"
    kubectl delete service "$name" --namespace "$namespace" --timeout=5m
  done <<<"$services"
else
  log "No cluster is running"
fi

for layer in workload platform; do
  tf_init "$layer"
  # Assigned on its own line so that a failed read stops the script.
  resources="$(tf_resources "$layer")"
  if [ -z "$resources" ]; then
    log "$layer is already empty"
    continue
  fi
  log "Destroying $layer"
  tf "$layer" destroy -input=false -auto-approve
  resources="$(tf_resources "$layer")"
  [ -z "$resources" ] || die "$layer still has resources in its state"
done

left="$(az group list --query "[?name=='$CLUSTER_RG' || starts_with(name, 'MC_${CLUSTER_RG}_')].name" -o tsv)"
[ -z "$left" ] || die "these resource groups are still there: $left"
log "Down. The platform and workload layers are empty."
