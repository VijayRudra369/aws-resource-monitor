
#!/bin/bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$PROJECT_DIR/config/config.env"

TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
REPORT="$PROJECT_DIR/output/cloudwatch_report_${TIMESTAMP}.json"

TEMP_DIR=$(mktemp -d)
trap 'rm -rf "$TEMP_DIR"' EXIT

ALARMS_FILE="$TEMP_DIR/alarms.json"
METRICS_FILE="$TEMP_DIR/metrics.json"

echo "Fetching CloudWatch information..."

aws cloudwatch describe-alarms \
    --region "$AWS_REGION" \
    --max-items 100 \
    --output json \
    --no-cli-pager > "$ALARMS_FILE"

aws cloudwatch list-metrics \
    --region "$AWS_REGION" \
    --max-items 20 \
    --output json \
    --no-cli-pager > "$METRICS_FILE"

jq -n \
    --slurpfile alarms "$ALARMS_FILE" \
    --slurpfile metrics "$METRICS_FILE" \
    '{
      AlarmSummary: {
        Retrieved: ($alarms[0].MetricAlarms | length),
        Alarms: [
          $alarms[0].MetricAlarms[]? |
          {
            AlarmName: .AlarmName,
            State: .StateValue,
            MetricName: .MetricName,
            Namespace: .Namespace
          }
        ]
      },
      MetricSummary: {
        Retrieved: ($metrics[0].Metrics | length),
        Metrics: [
          $metrics[0].Metrics[]? |
          {
            MetricName: .MetricName,
            Namespace: .Namespace
          }
        ]
      }
    }' > "$REPORT"

echo "CloudWatch monitoring completed."
echo "Report: $REPORT"

cat "$REPORT"

