#!/bin/bash

REGION=us-east-1

source .env

aws secretsmanager create-secret --region $REGION --name "$USER_SECRET_NAME" --secret-string "$EC2_DB_USER"
aws secretsmanager create-secret --region $REGION --name "$PASSWORD_SECRET_NAME" --secret-string "$EC2_DB_PASSWORD"