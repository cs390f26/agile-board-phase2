#!/bin/bash

REGION=us-east-1
USER_SECRET_NAME=CHANGEME
PASSWORD_SECRET_NAME=CHANGEME
DB_NAME=agile_board
REPO=https://github.com/cs390f26/agile-board-monolith.git
APP_DIR=/agile-board-monolith

EC2_DB_USER=$(aws secretsmanager get-secret-value --region $REGION --secret-id $USER_SECRET_NAME --query SecretString --output text)
EC2_DB_PASSWORD=$(aws secretsmanager get-secret-value --region $REGION --secret-id $PASSWORD_SECRET_NAME --query SecretString --output text)

dnf install -y git postgresql15-server postgresql15 python3.11 python3.11-pip

postgresql-setup --initdb
sed -i 's/ident/scram-sha-256/' /var/lib/pgsql/data/pg_hba.conf
systemctl enable --now postgresql

sudo -u postgres psql -c "CREATE USER $EC2_DB_USER WITH PASSWORD '$EC2_DB_PASSWORD';"
sudo -u postgres psql -c "CREATE DATABASE $DB_NAME OWNER $EC2_DB_USER;"

git clone $REPO $APP_DIR
cd $APP_DIR
python3.11 -m venv .venv
.venv/bin/pip install -r deploy/requirements.txt

echo "DB_URL=postgresql://$EC2_DB_USER:$EC2_DB_PASSWORD@127.0.0.1:5432/$DB_NAME" > .env

cp deploy/agile_board.service /etc/systemd/system/agile_board.service
systemctl daemon-reload
systemctl enable --now agile_board.service