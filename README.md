# AWS Resource Monitor

**Automated AWS Resource Monitoring, Security Auditing & Reporting using Bash and AWS CLI**

![AWS](https://img.shields.io/badge/Cloud-AWS-orange)
![Bash](https://img.shields.io/badge/Scripting-Bash-green)
![Linux](https://img.shields.io/badge/OS-Linux-blue)
![License](https://img.shields.io/badge/License-MIT-yellow)

## Overview

AWS Resource Monitor is a Bash-based cloud monitoring and reporting solution designed to automate AWS resource inventory collection, configuration checks, and monitoring reports.

The project integrates AWS CLI commands with Bash scripting and JSON processing using jq to collect information from multiple AWS services.

It generates structured JSON and CSV reports, performs selected security configuration checks, and supports automated daily execution through Linux Cron.

## Key Features

- Automated AWS resource inventory collection.
- Monitoring across six AWS service areas.
- EC2 instance inventory and CSV reporting.
- S3 bucket configuration and security checks.
- Lambda function inventory.
- IAM user information collection.
- CloudWatch alarm and metric monitoring.
- AWS monthly cost analysis using Cost Explorer.
- Automated resource health checks.
- Consolidated JSON reporting.
- Execution logs and error handling.
- Daily automated monitoring using Cron.

## AWS Services Monitored

| AWS Service | Monitoring Operations |
|---|---|
| Amazon EC2 | Instance ID, name, state, type, availability zone and IP addresses |
| Amazon S3 | Bucket names, creation dates and selected security configurations |
| AWS Lambda | Function names, runtime, memory, timeout and modification details |
| AWS IAM | IAM user inventory and password last-used information |
| Amazon CloudWatch | Alarm information and metric inventory |
| AWS Cost Explorer | Monthly unblended costs grouped by AWS service |

## Technology Stack

| Technology | Purpose |
|---|---|
| Amazon Web Services | Cloud infrastructure |
| AWS CLI | AWS resource interaction |
| Bash | Automation and scripting |
| jq | JSON processing |
| Linux / Ubuntu | Execution environment |
| Cron | Scheduled automation |
| Python | Supporting project functionality, where applicable |
| Git & GitHub | Version control and project hosting |

## Project Architecture

```text
                 AWS ACCOUNT
                      |
                      |
                   AWS CLI
                      |
                      |
              BASH MONITORING
                  main.sh
                      |
       +--------------+--------------+
       |              |              |
   EC2 Monitor    S3 Monitor    Lambda Monitor
       |              |              |
   IAM Monitor   CloudWatch      Cost Explorer
       |              |              |
       +--------------+--------------+
                      |
                      |
              RESOURCE COLLECTION
                      |
                HEALTH CHECKS
                      |
             JSON / CSV PROCESSING
                      |
          +-----------+-----------+
          |                       |
     JSON REPORTS             CSV REPORTS
          |                       |
          +-----------+-----------+
                      |
              CONSOLIDATED REPORT
                      |
                EXECUTION LOGS
```

## Project Structure

```text
aws-resource-monitor/
│
├── config/
│   ├── config.env
│   └── active-iam-policy.json
│
├── scripts/
│   ├── ec2-monitor.sh
│   ├── s3-monitor.sh
│   ├── lambda-monitor.sh
│   ├── iam-monitor.sh
│   ├── cloudwatch-monitor.sh
│   ├── cost-monitor.sh
│   └── health-check.sh
│
├── output/
│   └── Individual monitoring reports
│
├── reports/
│   └── Consolidated reports
│
├── logs/
│   └── Execution logs
│
├── main.sh
├── fix_main.py
├── .gitignore
└── README.md
```

*Note: Generated reports, local configuration files and account-specific policy snapshots are excluded from Git where appropriate.*

## Prerequisites

Before running the project, install:

- AWS CLI
- Bash
- jq
- Ubuntu / Linux environment
- Git

You also need an AWS account with appropriate IAM permissions.

## Configuration

Configure the project settings in:

```text
config/config.env
```

Example:

```bash
AWS_REGION="your-aws-region"
AWS_DEFAULT_OUTPUT="json"
```

Configure AWS credentials using:

```bash
aws configure
```

Verify the AWS identity:

```bash
aws sts get-caller-identity
```

**Security:** Never upload AWS access keys, secret keys, credentials, or sensitive configuration files to GitHub.

## Required IAM Permissions

The monitoring identity requires appropriate read permissions for the services being monitored.

| Service | Example IAM Actions |
|---|---|
| EC2 | ec2:DescribeInstances |
| S3 | s3:ListAllMyBuckets, s3:GetBucketEncryption, s3:GetBucketPublicAccessBlock |
| Lambda | lambda:ListFunctions |
| IAM | iam:ListUsers, iam:GetUser |
| CloudWatch | cloudwatch:DescribeAlarms, cloudwatch:ListMetrics |
| Cost Explorer | ce:GetCostAndUsage |

Additional permissions may be required depending on the exact API operations and health checks implemented.

Apply least-privilege access and avoid unnecessary administrative permissions.

## Running the Project

Navigate to the project directory:

```bash
cd ~/aws-resource-monitor
```

Make the scripts executable:

```bash
chmod +x main.sh scripts/*.sh
```

Execute the monitoring system:

```bash
./main.sh
```

The main script coordinates the monitoring modules and generates the available reports.

## Automated Scheduling Using Cron

The project supports daily automated execution using Linux Cron.

Example schedule:

```cron
0 9 * * * cd /home/vijay/aws-resource-monitor && /bin/bash ./main.sh >> /home/vijay/aws-resource-monitor/logs/cron.log 2>&1
```

This schedules monitoring every day at 9:00 AM, using the system's local timezone.

Check scheduled jobs:

```bash
crontab -l
```

Check execution logs:

```bash
tail -f ~/aws-resource-monitor/logs/cron.log
```

## Reports and Output

The monitoring system produces structured reports, including:

| Report | Description |
|---|---|
| JSON Reports | Individual AWS service inventory |
| CSV Report | EC2 instance inventory |
| Consolidated JSON | Combined monitoring information |
| Health Report | Selected AWS configuration checks |
| Execution Logs | Monitoring execution details and errors |

Example EC2 report information:

```text
ID: i-xxxxxxxx | Name: WebServer | State: running | Type: t2.micro
```

Actual report contents depend on the AWS resources available in the configured account.

## Security Considerations

- Secure AWS credential management.
- IAM least-privilege access.
- Git exclusion of sensitive configuration files.
- Selected S3 security configuration checks.
- Monitoring execution logs.
- Separation of monitoring and remediation permissions.

## Future Enhancements

- Email and alert notifications.
- Web-based monitoring dashboard.
- Additional AWS security configuration checks.
- Historical resource tracking.
- Advanced cost optimization recommendations.
- Expanded automated remediation workflows.

## Learning Outcomes

Through this project, the following practical skills are developed:

- AWS cloud resource management.
- AWS CLI operations.
- Bash scripting and automation.
- IAM permissions and access control.
- JSON and CSV data processing.
- Linux Cron scheduling.
- Cloud monitoring and security auditing.
- Git and GitHub project management.

## Author

**Vijay Rudraraju**

B.Tech – Computer Science and Engineering

GitHub: [VijayRudra369](https://github.com/VijayRudra369)

---

If you find this project useful, consider giving the repository a star.
