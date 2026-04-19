# CloudWatch Alarms Bulk SNS Topic Assignment

![Bash](https://img.shields.io/badge/Bash-4EAA25?style=flat&logo=gnubash&logoColor=white)
![AWS CLI](https://img.shields.io/badge/AWS_CLI-FF9900?style=flat&logo=amazonaws&logoColor=white)
![CloudWatch](https://img.shields.io/badge/CloudWatch-FF4F00?style=flat&logo=amazonaws&logoColor=white)
![SNS](https://img.shields.io/badge/SNS-FF9900?style=flat&logo=amazonaws&logoColor=white)

## Overview

This Bash script bulk-updates CloudWatch alarms to add an SNS topic notification action. It is designed for Cloud Operations teams that need to standardize alarm notifications across their infrastructure or migrate alarms to new SNS topics without manual reconfiguration.

The script operates in **dry-run mode by default**, allowing safe validation before applying changes.

---

## Why This Exists

Managing CloudWatch alarm notifications at scale is tedious and error-prone when done manually. This solution enables:

- **Centralized notification management** – Ensure all alarms notify the correct SNS topics
- **Safe bulk operations** – Dry-run mode previews changes before execution
- **Selective updates** – Regex filtering for targeted alarm updates
- **Audit compliance** – Verify all alarms have proper notification channels

---

## Key Features

✅ Bulk SNS topic assignment to CloudWatch alarms  
✅ Dry-run mode for safe validation before execution  
✅ Regex filtering to target specific alarms  
✅ Automatic duplicate detection (skips alarms already configured)  
✅ Progress tracking with clear console output  
✅ Read-only field removal for safe API calls  
✅ Error handling with `set -euo pipefail`  

---

## Architecture

```
AWS CLI (Bash Script)
        ↓
describe-alarms → Get all CloudWatch alarms in region
        ↓
Filter by regex pattern (optional)
        ↓
Check current AlarmActions
        ↓
Skip if SNS topic already configured
        ↓
Add SNS topic to AlarmActions
        ↓
Remove read-only fields (StateValue, AlarmArn, etc.)
        ↓
put-metric-alarm → Update alarm configuration
        ↓
Summary report (updated, skipped)
```

---

## Prerequisites

### 1. AWS CLI

Ensure AWS CLI v2 is installed and configured:

```bash
aws --version
aws configure
```

### 2. IAM Permissions

The executing IAM user/role needs:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "cloudwatch:DescribeAlarms",
        "cloudwatch:PutMetricAlarm"
      ],
      "Resource": "*"
    }
  ]
}
```

### 3. Required Tools

- **jq** – JSON processor for alarm manipulation

Install on macOS:
```bash
brew install jq
```

Install on Linux:
```bash
sudo apt-get install jq  # Debian/Ubuntu
sudo yum install jq      # RedHat/CentOS
```

---

## Usage

### Step 1: Configure the Script

Edit the configuration section in `update-alarms.sh`:

```bash
REGION="us-east-1"
SNS_ARN="arn:aws:sns:us-east-1:111111111111:CloudWatchAlerts"
DRY_RUN=true
FILTER_REGEX=".*"  # Match all alarms
```

**Configuration Options:**

| Variable | Description | Example |
|----------|-------------|---------|
| `REGION` | AWS region to target | `us-east-1` |
| `SNS_ARN` | SNS topic ARN to add | `arn:aws:sns:us-east-1:123456789012:MyTopic` |
| `DRY_RUN` | Preview mode (no changes) | `true` or `false` |
| `FILTER_REGEX` | Regex to filter alarm names | `"^production-.*"` |

### Step 2: Dry Run (Recommended)

Run in dry-run mode to preview changes:

```bash
chmod +x update-alarms.sh
./update-alarms.sh
```

**Example output:**

```
================================================
CloudWatch Alarms SNS Topic Assignment
================================================
Region:     us-east-1
SNS Topic:  arn:aws:sns:us-east-1:111111111111:CloudWatchAlerts
Dry Run:    true
Filter:     .*
================================================

🔍 Fetching CloudWatch alarms from region us-east-1...
📊 Found 47 alarms to process

🔍 Processing: production-web-server-cpu-high
   🧪 Dry-run: Would add SNS topic to alarm

🔍 Processing: production-database-connections
   ✅ Already configured

================================================
Execution Summary
================================================
Total alarms:       47
Updated:            23
Skipped:            24
================================================

⚠️  This was a DRY RUN - no changes were made
Set DRY_RUN=false to apply changes
```

### Step 3: Execute Changes

Once validated, set `DRY_RUN=false` and run:

```bash
./update-alarms.sh
```

---

## Filter Examples

### Update only production alarms

```bash
FILTER_REGEX="^production-.*"
```

### Update alarms for specific service

```bash
FILTER_REGEX=".*web-server.*"
```

### Update all EC2 alarms

```bash
FILTER_REGEX="^EC2-.*"
```

### Update all except test alarms

```bash
FILTER_REGEX="^(?!test-).*"
```

---

## Example Use Cases

- **Centralized Alerting** – Migrate all alarms to a new centralized SNS topic
- **Multi-Team Notifications** – Add additional SNS topics for cross-team visibility
- **Compliance Enforcement** – Ensure all production alarms notify security team
- **Migration Projects** – Bulk-update alarms when restructuring AWS accounts
- **Incident Response** – Temporarily add on-call SNS topics to critical alarms

---

## Safety Features

- ✅ **Dry-run mode by default** – Prevents accidental changes
- ✅ **Duplicate detection** – Skips alarms already configured with the SNS topic
- ✅ **Strict error handling** – Script exits on any error (`set -euo pipefail`)
- ✅ **Read-only field removal** – Automatically removes fields that can't be updated
- ✅ **Summary reporting** – Clear visibility into what was changed

---

## Read-Only Fields Removed

The script automatically removes these read-only fields before updating alarms:

- `AlarmArn` – Managed by AWS
- `StateValue` – Current alarm state (OK, ALARM, INSUFFICIENT_DATA)
- `StateReason` – Reason for current state
- `StateReasonData` – JSON data for state reason
- `StateUpdatedTimestamp` – Last state change timestamp
- `StateTransitionedTimestamp` – State transition timestamp
- `AlarmConfigurationUpdatedTimestamp` – Last configuration update timestamp

---

## Important Notes

> **Warning:** Always run in **dry-run mode** first to validate changes before execution.

> **Note:** This script **adds** the SNS topic to existing `AlarmActions` without removing existing actions. To replace actions entirely, modify the jq command.

> **Tip:** For large-scale operations (100+ alarms), consider adding progress indicators or logging to a file.

---

## Security Considerations

- ✅ Uses AWS CLI credentials (respects AWS credential chain)
- ✅ Supports IAM roles and temporary credentials
- ✅ No hardcoded credentials in script
- ✅ Follows principle of least privilege (only CloudWatch permissions needed)
- ✅ Audit trail via CloudTrail for all alarm modifications

---

## Troubleshooting

### Error: "jq: command not found"

Install jq:
```bash
brew install jq  # macOS
sudo apt-get install jq  # Linux
```

### Error: "An error occurred (ValidationError)"

Check that:
- SNS topic ARN is valid and exists in the same region
- IAM permissions include `cloudwatch:PutMetricAlarm`
- Alarm configuration is valid (not corrupted)

### No alarms found

Verify:
- AWS CLI is configured for correct region
- IAM permissions include `cloudwatch:DescribeAlarms`
- Alarms actually exist in the specified region

---

## Advanced Usage

### Add to multiple SNS topics

Modify the jq command:

```bash
updated_alarm=$(echo "$alarm_json" | jq "
  .AlarmActions += [
    \"$SNS_ARN\",
    \"arn:aws:sns:us-east-1:111111111111:SecondaryTopic\"
  ] |
  ...
")
```

### Process specific alarm list

Replace the alarm fetching section:

```bash
alarm_names="alarm1 alarm2 alarm3"
```

### Log to file

```bash
./update-alarms.sh | tee alarm-update-$(date +%Y%m%d-%H%M%S).log
```

---

## Contributing

This script is production-ready but can be enhanced with:

- Parallel processing for faster bulk updates
- CSV export of changes made
- Rollback functionality
- Multi-region support

---

## License

This script is provided as-is for operational use in AWS environments.
