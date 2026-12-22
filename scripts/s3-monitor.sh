
#!/bin/bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$PROJECT_DIR/config/config.env"

TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
REPORT="$PROJECT_DIR/output/s3_report_${TIMESTAMP}.json"

echo "Fetching S3 buckets..."

aws s3api list-buckets \
  --region "$AWS_REGION" \
  --output json |
jq '[
  .Buckets[]? |
  {
    BucketName: .Name,
    CreationDate: .CreationDate
  }
]' > "$REPORT"

echo "S3 monitoring completed."
echo "Total buckets: $(jq 'length' "$REPORT")"
echo "Report: $REPORT"

cat "$REPORT"
