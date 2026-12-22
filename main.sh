#!/bin/bash

set -uo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

source "$PROJECT_DIR/config/config.env"

mkdir -p "$PROJECT_DIR/output"
mkdir -p "$PROJECT_DIR/logs"
mkdir -p "$PROJECT_DIR/reports"

RUN_ID=$(date +"%Y%m%d_%H%M%S")
LOG_FILE="$PROJECT_DIR/logs/monitor_${RUN_ID}.log"
SUMMARY_REPORT="$PROJECT_DIR/reports/aws_monitoring_summary_${RUN_ID}.json"

exec > >(tee -a "$LOG_FILE") 2>&1

MODULES=(
  "ec2-monitor.sh"
  "s3-monitor.sh"
  "lambda-monitor.sh"
  "iam-monitor.sh"
  "cloudwatch-monitor.sh"
  "cost-monitor.sh"
)

declare -A MODULE_STATUS

SUCCESS=0
FAILED=0

echo "======================================"
echo "       AWS RESOURCE MONITOR"
echo "======================================"
echo "Region: $AWS_REGION"
echo "Started: $(date)"
echo "======================================"

for MODULE in "${MODULES[@]}"; do

    echo ""
    echo "Running: $MODULE"
    echo "--------------------------------------"

    if bash "$PROJECT_DIR/scripts/$MODULE"; then
        echo "STATUS: SUCCESS"
        MODULE_STATUS["$MODULE"]="SUCCESS"
        ((SUCCESS+=1))
    else
        echo "STATUS: FAILED"
        MODULE_STATUS["$MODULE"]="FAILED"
        ((FAILED+=1))
    fi

done

if [[ "$FAILED" -gt 0 ]]; then
    echo ""
    echo "ERROR: $FAILED monitoring module(s) failed."
    echo "Skipping consolidated report and health checks to prevent stale data."
    exit 1
fi

echo ""
echo "Generating consolidated monitoring report..."

latest_report() {
    find "$PROJECT_DIR/output" -maxdepth 1 -type f \
        -name "${1}*.json" \
        -printf '%T@ %p\n' |
        sort -nr |
        head -n 1 |
        cut -d' ' -f2-
}

EC2_REPORT=$(latest_report "ec2_report_")
S3_REPORT=$(latest_report "s3_report_")
LAMBDA_REPORT=$(latest_report "lambda_report_")
IAM_REPORT=$(latest_report "iam_report_")
CLOUDWATCH_REPORT=$(latest_report "cloudwatch_report_")
COST_REPORT=$(latest_report "cost_report_")

if [[ -z "$EC2_REPORT" || -z "$S3_REPORT" ||
      -z "$LAMBDA_REPORT" || -z "$IAM_REPORT" ||
      -z "$CLOUDWATCH_REPORT" || -z "$COST_REPORT" ]]; then
    echo "ERROR: One or more module reports are missing."
    exit 1
fi

if jq -n \
    --arg region "$AWS_REGION" \
    --arg generated "$(date -Is)" \
    --argjson success "$SUCCESS" \
    --argjson failed "$FAILED" \
    --arg ec2_status "${MODULE_STATUS[ec2-monitor.sh]:-NOT_RUN}" \
    --arg s3_status "${MODULE_STATUS[s3-monitor.sh]:-NOT_RUN}" \
    --arg lambda_status "${MODULE_STATUS[lambda-monitor.sh]:-NOT_RUN}" \
    --arg iam_status "${MODULE_STATUS[iam-monitor.sh]:-NOT_RUN}" \
    --arg cloudwatch_status "${MODULE_STATUS[cloudwatch-monitor.sh]:-NOT_RUN}" \
    --arg cost_status "${MODULE_STATUS[cost-monitor.sh]:-NOT_RUN}" \
    --slurpfile ec2 "$EC2_REPORT" \
    --slurpfile s3 "$S3_REPORT" \
    --slurpfile lambda "$LAMBDA_REPORT" \
    --slurpfile iam "$IAM_REPORT" \
    --slurpfile cloudwatch "$CLOUDWATCH_REPORT" \
    --slurpfile cost "$COST_REPORT" \
    '{
      Project: "AWS Resource Monitor",
      GeneratedAt: $generated,
      Region: $region,

      ExecutionSummary: {
        SuccessfulModules: $success,
        FailedModules: $failed,
        TotalModules: 6,
        Status: (if $failed == 0 then "SUCCESS" else "PARTIAL_FAILURE" end)
      },

      ModuleStatus: {
        EC2: $ec2_status,
        S3: $s3_status,
        Lambda: $lambda_status,
        IAM: $iam_status,
        CloudWatch: $cloudwatch_status,
        CostExplorer: $cost_status
      },

      Resources: {
        EC2: $ec2[0],
        S3: $s3[0],
        Lambda: $lambda[0],
        IAM: $iam[0],
        CloudWatch: $cloudwatch[0],
        CostExplorer: $cost[0]
      },

      ResourceSummary: {
        EC2Instances: ($ec2[0] | length),
        S3Buckets: ($s3[0] | length),
        LambdaFunctions: ($lambda[0] | length),
        IAMUsers: ($iam[0] | length),
        CloudWatchAlarms: ($cloudwatch[0].AlarmSummary.Retrieved // 0),
        CloudWatchMetrics: ($cloudwatch[0].MetricSummary.Retrieved // 0),
        TotalCost: ($cost[0].TotalCost.Amount // "N/A"),
        CostUnit: ($cost[0].TotalCost.Unit // "USD")
      }
    }' > "$SUMMARY_REPORT"; then

    echo "Consolidated report generated successfully."
    echo "Report: $SUMMARY_REPORT"

else
    echo "ERROR: Consolidated report generation failed."
    exit 1
fi

echo ""
echo "======================================"
echo "       RESOURCE HEALTH CHECKS"
echo "======================================"

if bash "$PROJECT_DIR/scripts/health-check.sh"; then
    HEALTH_REPORT=$(find "$PROJECT_DIR/reports" -maxdepth 1 -type f -name "health_report_*.json" -printf '%T@ %p\n' | sort -nr | head -n 1 | cut -d' ' -f2-)
    HEALTH_STATUS=$(jq -r '.OverallStatus // "UNKNOWN"' "$HEALTH_REPORT")
    echo "Health Check Status: $HEALTH_STATUS"
    echo "Health Report: $HEALTH_REPORT"
else
    echo "ERROR: Health checks execution failed."
    HEALTH_STATUS="FAILED"
fi

echo ""
echo "======================================"
echo "          MONITORING SUMMARY"
echo "======================================"
echo "Successful modules: $SUCCESS"
echo "Failed modules: $FAILED"
echo "Completed: $(date)"
echo "Log file: $LOG_FILE"
echo "Consolidated report: $SUMMARY_REPORT"
echo "======================================"

if [ "$FAILED" -gt 0 ]; then
    exit 1
fi
