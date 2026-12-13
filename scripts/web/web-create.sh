#!/bin/bash
set -euo pipefail
STAGE=${1:-dev}
case $STAGE in dev|prod) ;; *) echo "Usage: $0 [dev|prod]"; exit 1 ;; esac
REGION=us-east-1
NAME_FILE=$(dirname "$0")/bucket-$STAGE.txt
if [ -f "$NAME_FILE" ]; then
  BUCKET=$(cat "$NAME_FILE")
else
  BUCKET=agile-board-web-$STAGE-$(openssl rand -hex 4)
  echo "$BUCKET" > "$NAME_FILE"
fi

aws s3api create-bucket --bucket $BUCKET --region $REGION

aws s3api put-public-access-block --bucket $BUCKET --public-access-block-configuration \
  BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=false,RestrictPublicBuckets=false

aws s3api put-bucket-policy --bucket $BUCKET --policy "{
  \"Version\": \"2012-10-17\",
  \"Statement\": [{
    \"Effect\": \"Allow\",
    \"Principal\": \"*\",
    \"Action\": \"s3:GetObject\",
    \"Resource\": \"arn:aws:s3:::$BUCKET/*\"
  }]
}"

aws s3 website s3://$BUCKET --index-document index.html

echo "Website: http://$BUCKET.s3-website-$REGION.amazonaws.com"
