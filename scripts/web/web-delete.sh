#!/bin/bash
set -euo pipefail
STAGE=${1:-dev}
case $STAGE in dev|prod) ;; *) echo "Usage: $0 [dev|prod]"; exit 1 ;; esac
REGION=us-east-1
NAME_FILE=$(dirname "$0")/bucket-$STAGE.txt
[ -f "$NAME_FILE" ] || { echo "No $NAME_FILE. Nothing to delete."; exit 1; }
BUCKET=$(cat "$NAME_FILE")

aws s3 rb s3://$BUCKET --region $REGION --force
