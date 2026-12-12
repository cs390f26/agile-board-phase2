#!/bin/bash
# load balancer, target group and Auto Scaling group.
set -euo pipefail
STAGE=${1:-dev}
case $STAGE in dev|prod) ;; *) echo "Usage: $0 [dev|prod]"; exit 1 ;; esac
REGION=us-east-1
STACK=agile-board-$STAGE
TEMPLATE="$(dirname "$0")/../../deploy/template.yaml"

echo "Deploying stack $STACK. RDS takes several minutes on first create..."
aws cloudformation deploy --region $REGION \
  --stack-name $STACK \
  --template-file "$TEMPLATE" \
  --parameter-overrides Stage=$STAGE \
  --no-fail-on-empty-changeset

DNS=$(aws cloudformation describe-stacks --stack-name $STACK --region $REGION \
  --query "Stacks[0].Outputs[?OutputKey=='LoadBalancerDNSName'].OutputValue" --output text)

echo "API: http://$DNS"
echo "Health check: http://$DNS/health (instances may take a few minutes to become healthy)"
