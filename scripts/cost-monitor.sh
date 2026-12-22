#!/bin/bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$PROJECT_DIR/config/config.env"

TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
REPORT="$PROJECT_DIR/output/cost_report_${TIMESTAMP}.json"

START_DATE=$(date -u +%Y-%m-01)
END_DATE=$(date -u -d tomorrow +%Y-%m-%d)

echo "Fetching AWS cost information..."
echo "Period: $START_DATE to $END_DATE"

aws ce get-cost-and-usage \
  --region us-east-1 \
  --time-period Start="$START_DATE",End="$END_DATE" \
  --granularity MONTHLY \
  --metrics UnblendedCost \
  --group-by Type=DIMENSION,Key=SERVICE \
  --output json |
jq '{
  TimePeriod: .ResultsByTime[0].TimePeriod,
  TotalCost: {
    Amount: (.ResultsByTime[0].Total.UnblendedCost.Amount // "0"),
    Unit: (.ResultsByTime[0].Total.UnblendedCost.Unit // "USD")
  },
  Estimated: .ResultsByTime[0].Estimated,
  ServiceCosts: [
    .ResultsByTime[0].Groups[]? |
    {
      Service: .Keys[0],
      Amount: .Metrics.UnblendedCost.Amount,
      Unit: .Metrics.UnblendedCost.Unit
    }
  ]
}' > "$REPORT"

echo "Cost monitoring completed."
echo "Report: $REPORT"

cat "$REPORT"
