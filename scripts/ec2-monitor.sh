
#!/bin/bash

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

source "$PROJECT_DIR/config/config.env"

TIMESTAMP=$(date +"%Y%m%d_%H%M%S")

mkdir -p "$PROJECT_DIR/output"

JSON_FILE="$PROJECT_DIR/output/ec2_report_${TIMESTAMP}.json"
CSV_FILE="$PROJECT_DIR/output/ec2_report_${TIMESTAMP}.csv"

echo "======================================"
echo "       AWS EC2 RESOURCE MONITOR"
echo "======================================"
echo "Region: $AWS_REGION"
echo "Fetching EC2 instance information..."

aws ec2 describe-instances \
    --region "$AWS_REGION" \
    --output json |
jq '[
    .Reservations[].Instances[] |
    {
        InstanceID: .InstanceId,
        Name: ([.Tags[]? | select(.Key == "Name") | .Value][0] // "Unnamed"),
        InstanceType: .InstanceType,
        State: .State.Name,
        AvailabilityZone: .Placement.AvailabilityZone,
        PrivateIP: (.PrivateIpAddress // "N/A"),
        PublicIP: (.PublicIpAddress // "N/A")
    }
]' > "$JSON_FILE"

jq -r '
    ["Instance ID", "Name", "Instance Type", "State",
     "Availability Zone", "Private IP", "Public IP"],
    (.[] | [
        .InstanceID,
        .Name,
        .InstanceType,
        .State,
        .AvailabilityZone,
        .PrivateIP,
        .PublicIP
    ])
    | @csv
' "$JSON_FILE" > "$CSV_FILE"

INSTANCE_COUNT=$(jq 'length' "$JSON_FILE")

echo ""
echo "EC2 Monitoring Completed!"
echo "Total Instances: $INSTANCE_COUNT"
echo ""
echo "JSON Report: $JSON_FILE"
echo "CSV Report: $CSV_FILE"
echo ""

jq -r '
    .[] |
    "ID: \(.InstanceID) | Name: \(.Name) | State: \(.State) | Type: \(.InstanceType)"
' "$JSON_FILE"

echo ""
echo "======================================"
