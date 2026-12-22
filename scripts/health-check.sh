#!/bin/bash
set -uo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$PROJECT_DIR/config/config.env"

TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
REPORT="$PROJECT_DIR/reports/health_report_${TIMESTAMP}.json"

EC2_REPORT=$(ls -t "$PROJECT_DIR"/output/ec2_report_*.json 2>/dev/null | head -1)
S3_REPORT=$(ls -t "$PROJECT_DIR"/output/s3_report_*.json 2>/dev/null | head -1)
LAMBDA_REPORT=$(ls -t "$PROJECT_DIR"/output/lambda_report_*.json 2>/dev/null | head -1)
IAM_REPORT=$(ls -t "$PROJECT_DIR"/output/iam_report_*.json 2>/dev/null | head -1)
CLOUDWATCH_REPORT=$(ls -t "$PROJECT_DIR"/output/cloudwatch_report_*.json 2>/dev/null | head -1)
COST_REPORT=$(ls -t "$PROJECT_DIR"/output/cost_report_*.json 2>/dev/null | head -1)

for file in "$EC2_REPORT" "$S3_REPORT" "$LAMBDA_REPORT" "$IAM_REPORT" "$CLOUDWATCH_REPORT" "$COST_REPORT"; do
    if [[ -z "$file" || ! -f "$file" ]]; then
        echo "ERROR: A required monitoring report is missing."
        exit 1
    fi
done

CHECKS_FILE=$(mktemp)
trap 'rm -f "$CHECKS_FILE"' EXIT

add_check() {
    jq -cn \
        --arg resource "$1" \
        --arg status "$2" \
        --arg message "$3" \
        '{Resource:$resource, Status:$status, Message:$message}' >> "$CHECKS_FILE"
}

echo "Starting AWS resource health checks..."

EC2_COUNT=$(jq 'length' "$EC2_REPORT")

if [[ "$EC2_COUNT" -eq 0 ]]; then
    add_check "EC2" "NO_RESOURCES" "No EC2 instances found."
else
    add_check "EC2" "UNKNOWN" "EC2 inventory exists, but instance state details are not available in the current report."
fi

S3_COUNT=$(jq 'length' "$S3_REPORT")

if [[ "$S3_COUNT" -eq 0 ]]; then
    add_check "S3" "NO_RESOURCES" "No S3 buckets found."
else
    while IFS= read -r bucket; do
        if aws s3api head-bucket --bucket "$bucket" --no-cli-pager >/dev/null 2>&1; then
            add_check "S3:$bucket" "PASS" "Bucket is accessible to the monitoring IAM user."
        else
            add_check "S3:$bucket" "UNKNOWN" "Bucket accessibility could not be verified. Check permissions and bucket access."
        fi

        if aws s3api get-public-access-block --bucket "$bucket" --no-cli-pager > /dev/null 2>&1; then
            BLOCK=$(aws s3api get-public-access-block --bucket "$bucket" --query 'PublicAccessBlockConfiguration' --output json --no-cli-pager 2>/dev/null)
            if echo "$BLOCK" | jq -e '.BlockPublicAcls == true and .IgnorePublicAcls == true and .BlockPublicPolicy == true and .RestrictPublicBuckets == true' >/dev/null; then
                add_check "S3:$bucket PublicAccess" "PASS" "All four bucket-level public access block settings are enabled."
            else
                add_check "S3:$bucket PublicAccess" "WARNING" "One or more bucket-level public access block settings are disabled."
            fi
        else
            add_check "S3:$bucket PublicAccess" "UNKNOWN" "Public access block configuration could not be verified."
        fi

        if aws s3api get-bucket-encryption --bucket "$bucket" --no-cli-pager >/dev/null 2>&1; then
            add_check "S3:$bucket Encryption" "PASS" "Bucket encryption configuration exists."
        else
            add_check "S3:$bucket Encryption" "UNKNOWN" "Encryption could not be verified. Check bucket configuration and IAM permissions."
        fi
    done < <(jq -r '.[].BucketName' "$S3_REPORT")
fi

LAMBDA_COUNT=$(jq 'length' "$LAMBDA_REPORT")

if [[ "$LAMBDA_COUNT" -eq 0 ]]; then
    add_check "Lambda" "NO_RESOURCES" "No Lambda functions found."
else
    add_check "Lambda" "UNKNOWN" "Lambda inventory exists, but function state and error metrics are not available in the current report."
fi

IAM_COUNT=$(jq 'length' "$IAM_REPORT")

if [[ "$IAM_COUNT" -eq 0 ]]; then
    add_check "IAM" "NO_RESOURCES" "No IAM users found in the report."
else
    add_check "IAM" "INFO" "IAM users found. PasswordLastUsed alone is insufficient to assess overall IAM security."
fi

ALARM_COUNT=$(jq '.AlarmSummary.Retrieved // 0' "$CLOUDWATCH_REPORT")
METRIC_COUNT=$(jq '.MetricSummary.Retrieved // 0' "$CLOUDWATCH_REPORT")

if [[ "$ALARM_COUNT" -eq 0 ]]; then
    add_check "CloudWatch Alarms" "NO_ALARMS" "No CloudWatch alarms are configured in the report."
else
    add_check "CloudWatch Alarms" "INFO" "$ALARM_COUNT CloudWatch alarms found. Their states need separate inspection."
fi

add_check "CloudWatch Metrics" "INFO" "$METRIC_COUNT metric entries retrieved. Metric names alone do not establish service health."

COST=$(jq -r '.TotalCost.Amount // "0"' "$COST_REPORT")
ESTIMATED=$(jq -r '.Estimated // false' "$COST_REPORT")

if awk -v cost="$COST" 'BEGIN {exit !(cost > 5)}'; then
    add_check "AWS Cost" "WARNING" "Reported cost is $COST USD, above the default 5 USD threshold."
else
    add_check "AWS Cost" "PASS" "Reported cost is $COST USD, within the default 5 USD threshold."
fi

jq -s \
    --arg generated "$TIMESTAMP" \
    --arg region "$AWS_REGION" \
    --arg cost "$COST" \
    --arg estimated "$ESTIMATED" \
    '
    {
        Project: "AWS Resource Monitor",
        GeneratedAt: $generated,
        Region: $region,
        Cost: {
            Amount: $cost,
            Unit: "USD",
            Estimated: ($estimated == "true")
        },
        Checks: .,
        Summary: {
            TotalChecks: length,
            PASS: ([.[] | select(.Status == "PASS")] | length),
            WARNING: ([.[] | select(.Status == "WARNING")] | length),
            UNKNOWN: ([.[] | select(.Status == "UNKNOWN")] | length),
            INFO: ([.[] | select(.Status == "INFO")] | length),
            NO_RESOURCES: ([.[] | select(.Status == "NO_RESOURCES")] | length),
            NO_ALARMS: ([.[] | select(.Status == "NO_ALARMS")] | length)
        }
    }
    | .OverallStatus =
        if .Summary.WARNING > 0 then "WARNING"
        elif .Summary.UNKNOWN > 0 then "UNKNOWN"
        elif .Summary.PASS > 0 then "PASS"
        else "INFO"
        end
    ' "$CHECKS_FILE" > "$REPORT"

echo ""
echo "Health checks completed."
echo "Report: $REPORT"
echo ""

jq '{OverallStatus, Summary, Checks}' "$REPORT"
