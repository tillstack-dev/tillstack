# shellcheck shell=bash
# Shared settings and helpers. Sourced by the other scripts, never run directly.

export PREFIX="tillstack"
export ENVIRONMENT="dev"
export LOCATION="ukwest"
export SUBSCRIPTION_NAME="Pay-As-You-Go"

export STATE_RG="${PREFIX}-${ENVIRONMENT}-tfstate-rg"
export STATE_CONTAINER="tfstate"
export CLUSTER_RG="${PREFIX}-${ENVIRONMENT}-platform-rg"
export CLUSTER_NAME="${PREFIX}-${ENVIRONMENT}-aks"

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export ROOT

log() { printf '==> %s\n' "$*"; }
die() {
  printf 'ERROR: %s\n' "$*" >&2
  exit 1
}

# Stops unless the Azure CLI is signed in to the project's own subscription.
use_subscription() {
  local name
  name="$(az account show --query name -o tsv)" || die "not signed in to Azure. Run: az login"
  [ "$name" = "$SUBSCRIPTION_NAME" ] ||
    die "the active subscription is '$name'. Run: az account set --subscription $SUBSCRIPTION_NAME"
  ARM_SUBSCRIPTION_ID="$(az account show --query id -o tsv)"
  export ARM_SUBSCRIPTION_ID

  # Storage account names are unique across Azure: letters and digits, 24 at most.
  local hash
  hash="$(printf '%s' "$ARM_SUBSCRIPTION_ID" | sha256sum | cut -c1-6)"
  STATE_ACCOUNT="st${PREFIX//-/}${hash}"
  export STATE_ACCOUNT
}

state_exists() {
  local answer
  answer="$(az group exists --name "$STATE_RG")" || die "could not check for $STATE_RG"
  [ "$answer" = "true" ]
}

tf() {
  local layer="$1"
  shift
  terraform -chdir="$ROOT/terraform/$layer" "$@"
}

tf_init() {
  tf "$1" init -input=false -reconfigure \
    -backend-config="resource_group_name=$STATE_RG" \
    -backend-config="storage_account_name=$STATE_ACCOUNT" \
    -backend-config="container_name=$STATE_CONTAINER" \
    -backend-config="key=$1.tfstate" >/dev/null
}

# Prints what a layer manages. A layer that was never applied has no state yet.
tf_resources() {
  local out
  if out="$(tf "$1" state list 2>&1)"; then
    printf '%s' "$out"
  elif grep -q 'No state file was found' <<<"$out"; then
    return 0
  else
    die "could not read the $1 state: $out"
  fi
}
