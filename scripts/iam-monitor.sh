
#!/bin/bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$PROJECT_DIR/config/config.env"

TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
REPORT="$PROJECT_DIR/output/iam_report_${TIMESTAMP}.json"

echo "Fetching IAM users..."

aws iam list-users \
  --output json |
jq '[
  .Users[]? |
  {
    UserName: .UserName,
    UserId: .UserId,
    CreateDate: .CreateDate,
    PasswordLastUsed: (.PasswordLastUsed // "Never or unavailable")
  }
]' > "$REPORT"

echo "IAM monitoring completed."
echo "Total users: $(jq 'length' "$REPORT")"
echo "Report: $REPORT"

cat "$REPORT"
