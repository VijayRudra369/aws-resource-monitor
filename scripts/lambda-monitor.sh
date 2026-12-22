
#!/bin/bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$PROJECT_DIR/config/config.env"

TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
REPORT="$PROJECT_DIR/output/lambda_report_${TIMESTAMP}.json"

echo "Fetching Lambda functions..."

aws lambda list-functions \
  --region "$AWS_REGION" \
  --output json |
jq '[
  .Functions[]? |
  {
    FunctionName: .FunctionName,
    Runtime: (.Runtime // "N/A"),
    MemorySize: .MemorySize,
    Timeout: .Timeout,
    LastModified: .LastModified,
    State: (.State // "N/A")
  }
]' > "$REPORT"

echo "Lambda monitoring completed."
echo "Total functions: $(jq 'length' "$REPORT")"
echo "Report: $REPORT"

cat "$REPORT"
