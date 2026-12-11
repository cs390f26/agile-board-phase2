#!/bin/bash
set -euo pipefail
STAGE=${1:-dev}
case $STAGE in dev|prod) ;; *) echo "Usage: $0 [dev|prod]"; exit 1 ;; esac
REGION=us-east-1
STACK=agile-board-$STAGE

DNS=$(aws cloudformation describe-stacks --stack-name $STACK --region $REGION \
  --query "Stacks[0].Outputs[?OutputKey=='LoadBalancerDNSName'].OutputValue" --output text)

if [ -z "$DNS" ] || [ "$DNS" = "None" ]; then
  echo "No LoadBalancerDNSName output on stack $STACK. Is the API stack up?"; exit 1
fi

python3 seed_api.py "http://$DNS"