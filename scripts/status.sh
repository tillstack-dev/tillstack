#!/usr/bin/env bash
# Shows what this build has running in Azure. Changes nothing.
set -euo pipefail
# shellcheck source=scripts/lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

use_subscription
log "Resource groups named $PREFIX-$ENVIRONMENT-*"
az group list --query "[?contains(name, '$PREFIX-$ENVIRONMENT-')].{name:name, location:location}" -o table
log "Resources in the subscription, by type"
az resource list --query "[].type" -o tsv | sort | uniq -c
