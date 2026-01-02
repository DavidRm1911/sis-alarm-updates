#!/usr/bin/env bash

# ============================================================================
# CloudWatch Alarms Bulk SNS Topic Assignment
# ============================================================================
#
# Purpose:
#   Bulk-update CloudWatch alarms to add an SNS topic notification action.
#   Useful for centralizing alarm notifications or migrating to new SNS topics.
#
# Use Case:
#   - Cloud Operations teams standardizing alarm notifications
#   - Migrating alarms to new SNS topics without manual reconfiguration
#   - Auditing and ensuring all alarms have proper notification channels
#
# Author: Cloud Operations Team
# ============================================================================

set -euo pipefail

# ============================================================================
# CONFIGURATION
# ============================================================================

REGION="us-east-1"
SNS_ARN="arn:aws:sns:us-east-1:111111111111:CloudWatchAlerts"
DRY_RUN=true
FILTER_REGEX=".*"  # Match all alarms by default

# ============================================================================
# VALIDATION
# ============================================================================

if [ -z "$SNS_ARN" ]; then
  echo "❌ Error: SNS_ARN is not set"
  exit 1
fi

# ============================================================================
# EXECUTION
# ============================================================================

echo "================================================"
echo "CloudWatch Alarms SNS Topic Assignment"
echo "================================================"
echo "Region:     $REGION"
echo "SNS Topic:  $SNS_ARN"
echo "Dry Run:    $DRY_RUN"
echo "Filter:     $FILTER_REGEX"
echo "================================================"
echo

# Get all alarm names
echo "🔍 Fetching CloudWatch alarms from region $REGION..."
alarm_names=$(aws cloudwatch describe-alarms \
  --region "$REGION" \
  --query 'MetricAlarms[*].AlarmName' \
  --output text)

if [ -z "$alarm_names" ]; then
  echo "⚠️  No alarms found in region $REGION"
  exit 0
fi

UPDATED=0
SKIPPED=0
TOTAL=$(echo "$alarm_names" | wc -w)

echo "📊 Found $TOTAL alarms to process"
echo

# Process each alarm
for alarm in $alarm_names; do
  # Apply filter regex
  if ! [[ "$alarm" =~ $FILTER_REGEX ]]; then
    echo "⏭️  Skipped (filter): $alarm"
    ((SKIPPED++))
    continue
  fi

  echo "🔍 Processing: $alarm"

  # Get full alarm configuration
  alarm_json=$(aws cloudwatch describe-alarms \
    --region "$REGION" \
    --alarm-names "$alarm" \
    --query 'MetricAlarms[0]' \
    --output json)

  # Check if alarm already has this SNS topic configured
  current_actions=$(echo "$alarm_json" | jq -r '.AlarmActions[]?' 2>/dev/null || echo "")

  if echo "$current_actions" | grep -q "$SNS_ARN"; then
    echo "   ✅ Already configured"
    ((SKIPPED++))
    continue
  fi

  # Add SNS topic to AlarmActions and remove read-only fields
  updated_alarm=$(echo "$alarm_json" | jq "
    .AlarmActions += [\"$SNS_ARN\"] |
    del(
      .AlarmArn,
      .StateValue,
      .StateReason,
      .StateReasonData,
      .StateUpdatedTimestamp,
      .StateTransitionedTimestamp,
      .AlarmConfigurationUpdatedTimestamp
    )
  ")

  if [ "$DRY_RUN" = true ]; then
    echo "   🧪 Dry-run: Would add SNS topic to alarm"
  else
    echo "$updated_alarm" > /tmp/alarm.json
    aws cloudwatch put-metric-alarm \
      --region "$REGION" \
      --cli-input-json file:///tmp/alarm.json
    echo "   ✅ Updated successfully"
    ((UPDATED++))
  fi

  echo
done

# ============================================================================
# SUMMARY
# ============================================================================

echo "================================================"
echo "Execution Summary"
echo "================================================"
echo "Total alarms:       $TOTAL"
echo "Updated:            $UPDATED"
echo "Skipped:            $SKIPPED"
echo "================================================"

if [ "$DRY_RUN" = true ]; then
  echo
  echo "⚠️  This was a DRY RUN - no changes were made"
  echo "Set DRY_RUN=false to apply changes"
fi
