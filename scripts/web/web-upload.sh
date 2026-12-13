#!/bin/bash
set -euo pipefail
STAGE=${1:-dev}
case $STAGE in dev|prod) ;; *) echo "Usage: $0 [dev|prod]"; exit 1 ;; esac
REGION=us-east-1
NAME_FILE=$(dirname "$0")/bucket-$STAGE.txt
[ -f "$NAME_FILE" ] || { echo "No $NAME_FILE. Run web-create.sh $STAGE first."; exit 1; }
BUCKET=$(cat "$NAME_FILE")
STACK=agile-board-$STAGE

DNS=$(aws cloudformation describe-stacks --stack-name $STACK --region $REGION \
  --query "Stacks[0].Outputs[?OutputKey=='LoadBalancerDNSName'].OutputValue" --output text)
if [ -z "$DNS" ] || [ "$DNS" = "None" ]; then
  echo "No LoadBalancerDNSName output on stack $STACK. Is the API stack up?"; exit 1
fi

aws s3 sync ui/ s3://$BUCKET --region $REGION --delete --exclude config.js

echo "const API_BASE = \"http://$DNS\";" | \
  aws s3 cp - s3://$BUCKET/config.js --region $REGION --content-type application/javascript

echo "Website: http://$BUCKET.s3-website-$REGION.amazonaws.com"
echo "API:     http://$DNS"
