#!/bin/bash
set -euo pipefail
STAGE=${1:-dev}
case $STAGE in dev|prod) ;; *) echo "Usage: $0 [dev|prod]"; exit 1 ;; esac
REGION=us-east-1
STACK=agile-board-$STAGE

# Read the load balancer address from the stack. The AWS CLI prints "None" if it isn't there yet.
DNS=$(aws cloudformation describe-stacks --stack-name $STACK --region $REGION \
  --query "Stacks[0].Outputs[?OutputKey=='LoadBalancerDNSName'].OutputValue | [0]" --output text)

if [ "$DNS" = "None" ]; then
  echo "No load balancer address on stack $STACK. Is the API stack up?"
  exit 1
fi

# seed_api.py sits next to this script, so this works from any folder
python3 "$(dirname "$0")/seed_api.py" "http://$DNS"