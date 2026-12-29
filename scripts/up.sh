#!/usr/bin/env bash
# Builds the platform layer, then the workload layer.
# Shows each plan and asks before applying. Set YES=1 to run unattended.
set -euo pipefail
# shellcheck source=scripts/lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

use_subscription
state_exists || die "no state storage yet. Run: make bootstrap"

for layer in platform workload; do
  log "Planning $layer"
  tf_init "$layer"
  tf "$layer" plan -input=false -out=tfplan
  if [ "${YES:-0}" != "1" ]; then
    [ -t 0 ] || die "not a terminal, so nobody can approve this. Set YES=1 to run unattended."
    read -r -p "Apply $layer? This can cost money. Type yes: " answer
    [ "$answer" = "yes" ] || die "stopped before applying $layer"
  fi
  tf "$layer" apply -input=false tfplan
  rm -f "$ROOT/terraform/$layer/tfplan"
done
log "Up. Remember: make down"
