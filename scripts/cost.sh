#!/usr/bin/env bash
# Shows this month's cost so far, by resource group. Figures lag by up to a day.
set -euo pipefail
# shellcheck source=scripts/lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

use_subscription
az rest --method post \
  --url "https://management.azure.com/subscriptions/$ARM_SUBSCRIPTION_ID/providers/Microsoft.CostManagement/query?api-version=2025-03-01" \
  --body '{"type":"ActualCost","timeframe":"MonthToDate","dataset":{"granularity":"None","aggregation":{"total":{"name":"Cost","function":"Sum"}},"grouping":[{"type":"Dimension","name":"ResourceGroupName"}]}}' \
  --query "properties.rows" -o json |
  jq -r 'if length == 0 then "No costs recorded this month." else (.[] | "\(.[2]) \(.[0] * 100 | round / 100)  \(.[1])"), "Total: \(map(.[0]) | add * 100 | round / 100)" end'
