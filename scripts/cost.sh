#!/usr/bin/env bash
# Shows this month's cost so far, by resource group. Figures lag by up to a day,
# and a new subscription can take 48 hours to show any.
set -euo pipefail
# shellcheck source=scripts/lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

use_subscription
url="https://management.azure.com/subscriptions/$ARM_SUBSCRIPTION_ID/providers/Microsoft.CostManagement/query?api-version=2025-03-01"
body='{"type":"ActualCost","timeframe":"MonthToDate","dataset":{"granularity":"None","aggregation":{"total":{"name":"Cost","function":"Sum"}},"grouping":[{"type":"Dimension","name":"ResourceGroupName"}]}}'

# Azure often answers "Too Many Requests" here and asks for a wait of a few seconds.
rows=""
for attempt in 1 2 3 4 5 6; do
  if rows="$(az rest --only-show-errors --method post --url "$url" --body "$body" \
    --query "properties.rows" -o json 2>&1)"; then
    break
  fi
  if grep -q "doesn't have valid WebDirect/AIRS offer type" <<<"$rows"; then
    die "Azure has no cost data for this subscription yet. That can take 48 hours when it is new."
  fi
  grep -q 'Too Many Requests' <<<"$rows" || die "$rows"
  [ "$attempt" -lt 6 ] || die "Azure is still busy. Try again in a few minutes."
  log "Azure is busy, trying again in 10 seconds"
  sleep 10
done

jq -r 'def pounds: . * 100 | round / 100;
  if length == 0 then "No costs recorded this month."
  else (.[] | "\(.[2]) \(.[0] | pounds)  \(.[1])"), "Total: \(map(.[0]) | add | pounds)"
  end' <<<"$rows"
