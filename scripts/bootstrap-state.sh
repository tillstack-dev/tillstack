#!/usr/bin/env bash
# Creates the Azure storage that holds Terraform state. Safe to run again.
# Terraform cannot create this itself, because it needs somewhere to keep state first.
set -euo pipefail
# shellcheck source=scripts/lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

use_subscription

log "Resource group $STATE_RG"
az group create --name "$STATE_RG" --location "$LOCATION" --output none --tags \
  project="$PREFIX" environment="$ENVIRONMENT" owner=okoroot \
  managed-by=bootstrap-script cost-centre=portfolio ttl=permanent

log "Storage account $STATE_ACCOUNT"
az storage account create --name "$STATE_ACCOUNT" --resource-group "$STATE_RG" \
  --location "$LOCATION" --sku Standard_LRS --kind StorageV2 \
  --min-tls-version TLS1_2 --https-only true \
  --allow-blob-public-access false --allow-shared-key-access false --output none

log "Versioning and 14-day recovery for deleted state"
az storage account blob-service-properties update --account-name "$STATE_ACCOUNT" \
  --resource-group "$STATE_RG" --enable-versioning true \
  --enable-delete-retention true --delete-retention-days 14 --output none

log "Data access for the signed-in user"
account_id="$(az storage account show --name "$STATE_ACCOUNT" --resource-group "$STATE_RG" --query id -o tsv)"
user_id="$(az ad signed-in-user show --query id -o tsv)"
az role assignment create --assignee-object-id "$user_id" --assignee-principal-type User \
  --role "Storage Blob Data Contributor" --scope "$account_id" --output none

log "Container $STATE_CONTAINER (new access can take a few minutes to work)"
for attempt in $(seq 1 20); do
  if az storage container create --name "$STATE_CONTAINER" --account-name "$STATE_ACCOUNT" \
    --auth-mode login --output none 2>/dev/null; then
    log "State storage is ready"
    exit 0
  fi
  log "Waiting for access, attempt $attempt of 20"
  sleep 15
done
die "the container could not be created. Run this script again in a few minutes."
