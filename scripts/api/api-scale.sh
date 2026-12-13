#!/bin/bash
# Load tests the API through the load balancer with hey (brew install hey).
#   ladder: 30 seconds at each worker count, to see where response times start to climb.
#   scale:  heavy load until Auto Scaling adds instances, then no load until it scales back in.
# Results are printed and saved in load-test-results/.
# Usage: scripts/api/api-scale.sh [dev|prod] [ladder|scale|all]
set -euo pipefail
STAGE=${1:-dev}
MODE=${2:-all}
USAGE="Usage: $0 [dev|prod] [ladder|scale|all]"
case $STAGE in dev|prod) ;; *) echo "$USAGE"; exit 1 ;; esac
case $MODE in ladder|scale|all) ;; *) echo "$USAGE"; exit 1 ;; esac
REGION=us-east-1
STACK=agile-board-$STAGE

LADDER_WORKERS="1 2 4 8 50 100 200 300 400"
LADDER_TIME=30s
SCALE_WORKERS=400
SCALE_MINUTES=15
SCALE_IN_MINUTES=30
ENDPOINT=/api/summary_json
TIME_FORMAT=%Y-%m-%dT%H:%M:%SZ

if ! command -v hey >/dev/null; then
  echo "hey is not installed. Install it with: brew install hey"
  exit 1
fi

DNS=$(aws cloudformation describe-stacks --stack-name $STACK --region $REGION \
  --query "Stacks[0].Outputs[?OutputKey=='LoadBalancerDNSName'].OutputValue | [0]" --output text)
if [ "$DNS" = "None" ]; then
  echo "No load balancer address on stack $STACK. Is the API stack up?"
  exit 1
fi
URL="http://$DNS$ENDPOINT"

ASG=$(aws cloudformation describe-stack-resource --stack-name $STACK --region $REGION \
  --logical-resource-id AppAutoScalingGroup --query "StackResourceDetail.PhysicalResourceId" --output text)

mkdir -p load-test-results
RESULTS_FILE="load-test-results/$STAGE-$(date +%Y%m%d-%H%M).txt"

log() {
  echo "$1" | tee -a "$RESULTS_FILE"
}

# Prints: slowest, fastest, average, requests per second, errors (responses that weren't 200, and failed requests)
run_hey() {
  local workers=$1
  local duration=$2
  hey -z "$duration" -c "$workers" "$URL" | awk '
    /Slowest:/                  { slowest = $2 }
    /Fastest:/                  { fastest = $2 }
    /Average:/                  { average = $2 }
    /Requests\/sec:/            { per_second = $2 }
    /Status code distribution:/ { section = "status" }
    /Error distribution:/       { section = "errors" }
    section == "status" && /^ *\[[0-9]+\]/ && !/\[200\]/ { errors += $2 }
    section == "errors" && /^ *\[[0-9]+\]/ { gsub(/[^0-9]/, "", $1); errors += $1 }
    END { printf "%s, %s, %s, %s, %d", slowest, fastest, average, per_second, errors }'
}

in_service() {
  aws autoscaling describe-auto-scaling-groups --region $REGION --auto-scaling-group-names "$ASG" \
    --query "length(AutoScalingGroups[0].Instances[?LifecycleState=='InService'])" --output text
}

wanted() {
  aws autoscaling describe-auto-scaling-groups --region $REGION --auto-scaling-group-names "$ASG" \
    --query "AutoScalingGroups[0].DesiredCapacity" --output text
}

# The group's latest average CPU. CloudWatch runs a few minutes behind.
average_cpu() {
  local start
  local cpu
  # macOS and Linux write "15 minutes ago" differently
  start=$(date -u -v-15M +$TIME_FORMAT 2>/dev/null || date -u -d "15 minutes ago" +$TIME_FORMAT)
  cpu=$(aws cloudwatch get-metric-statistics --region $REGION --namespace AWS/EC2 --metric-name CPUUtilization \
    --dimensions Name=AutoScalingGroupName,Value="$ASG" --statistics Average --period 60 \
    --start-time "$start" --end-time "$(date -u +$TIME_FORMAT)" \
    --query "sort_by(Datapoints, &Timestamp)[-1].Average" --output text)
  if [ "$cpu" = "None" ]; then
    echo "-"
  else
    printf "%.1f" "$cpu"
  fi
}

# State of one of the scaling policy's alarms: AlarmHigh or AlarmLow
alarm_state() {
  aws cloudwatch describe-alarms --region $REGION --alarm-name-prefix "TargetTracking-$ASG-$1" \
    --query "MetricAlarms[0].StateValue" --output text
}

log "Load test of $URL ($(date))"

if [ "$MODE" != scale ]; then
  log ""
  log "Ladder test, $LADDER_TIME per run"
  log "hey workers (-c) - slowest, fastest, average, requests per second, errors, instances"
  for WORKERS in $LADDER_WORKERS; do
    log "$WORKERS - $(run_hey "$WORKERS" $LADDER_TIME), $(in_service)"
  done
fi

if [ "$MODE" != ladder ]; then
  log ""
  log "Scale-out test, $SCALE_WORKERS workers for $SCALE_MINUTES minutes"
  log "minute - slowest, fastest, average, requests per second, errors, in service, wanted, CPU %, high alarm, low alarm"
  MOST_WANTED=1
  for MINUTE in $(seq 1 $SCALE_MINUTES); do
    RESULT=$(run_hey $SCALE_WORKERS 60s)
    WANTED=$(wanted)
    if [ "$WANTED" -gt "$MOST_WANTED" ]; then
      MOST_WANTED=$WANTED
    fi
    log "$MINUTE - $RESULT, $(in_service), $WANTED, $(average_cpu), $(alarm_state AlarmHigh), $(alarm_state AlarmLow)"
  done

  log ""
  if [ "$MOST_WANTED" -eq 1 ]; then
    log "The group never scaled out: average CPU stayed under the 50% target."
  else
    log "Scale-in test, no load, checked every minute for up to $SCALE_IN_MINUTES minutes"
    log "minute - in service, wanted, CPU %, high alarm, low alarm"
    for MINUTE in $(seq 1 $SCALE_IN_MINUTES); do
      sleep 60
      IN_SERVICE=$(in_service)
      WANTED=$(wanted)
      log "$MINUTE - $IN_SERVICE, $WANTED, $(average_cpu), $(alarm_state AlarmHigh), $(alarm_state AlarmLow)"
      if [ "$IN_SERVICE" -eq 1 ] && [ "$WANTED" -eq 1 ]; then
        log "Back to 1 instance."
        break
      fi
    done
  fi
fi

log ""
log "Saved to $RESULTS_FILE"
