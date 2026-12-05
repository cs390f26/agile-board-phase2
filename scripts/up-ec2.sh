#!/bin/bash

REGION=us-east-1
NAME=agile_board
INSTANCE_TYPE=t3.micro
KEY_NAME=CHANGEME
INSTANCE_PROFILE=CHANGEME
AMI=resolve:ssm:/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64

export AWS_DEFAULT_REGION=$REGION

aws ec2 create-security-group --group-name $NAME --description "$NAME ssh and http"
aws ec2 authorize-security-group-ingress --group-name $NAME --protocol tcp --port 22 --cidr 0.0.0.0/0
aws ec2 authorize-security-group-ingress --group-name $NAME --protocol tcp --port 80 --cidr 0.0.0.0/0

INSTANCE_ID=$(aws ec2 run-instances \
  --image-id $AMI \
  --instance-type $INSTANCE_TYPE \
  --key-name $KEY_NAME \
  --iam-instance-profile Name=$INSTANCE_PROFILE \
  --security-groups $NAME \
  --user-data file://deploy/userdata.sh \
  --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=$NAME}]" \
  --query 'Instances[0].InstanceId' --output text)

aws ec2 wait instance-running --instance-ids $INSTANCE_ID

IP=$(aws ec2 describe-instances --instance-ids $INSTANCE_ID --query 'Reservations[0].Instances[0].PublicIpAddress' --output text)

echo "http://$IP"