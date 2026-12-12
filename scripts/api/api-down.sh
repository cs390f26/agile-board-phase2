#!/bin/bash
# Deletes the API stack and everything in it, including the RDS database and its data.
set -euo pipefail
STAGE=${1:-dev}
case $STAGE in dev|prod) ;; *) echo "Usage: $0 [dev|prod]"; exit 1 ;; esac
REGION=us-east-1
STACK=agile-board-$STAGE

echo "Deleting stack $STACK. This takes several minutes, mostly for RDS..."
aws cloudformation delete-stack --stack-name $STACK --region $REGION
aws cloudformation wait stack-delete-complete --stack-name $STACK --region $REGION
echo "Stack $STACK deleted."
