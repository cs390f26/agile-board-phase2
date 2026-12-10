#!/bin/bash
set -euo pipefail
STAGE=${1:-dev}
case $STAGE in dev|prod) ;; *) echo "Usage: $0 [dev|prod]"; exit 1 ;; esac
REGION=us-east-1
ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
BUCKET=agile-board-web-$STAGE-$ACCOUNT

aws s3 rb s3://$BUCKET --region $REGION --force
