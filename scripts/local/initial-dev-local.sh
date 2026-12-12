#!/bin/bash

source .env
brew services start $LOCAL_PG

python3 -m venv .venv
source .venv/bin/activate
.venv/bin/pip install -r deploy/requirements.txt

psql postgres -c "DROP DATABASE IF EXISTS $DB_NAME;"
psql postgres -c "DROP DATABASE IF EXISTS $TEST_DB_NAME;"
psql postgres -c "CREATE USER $DB_USER WITH PASSWORD '$DB_PASSWORD';"
psql postgres -c "CREATE DATABASE $DB_NAME OWNER $DB_USER;"
psql postgres -c "CREATE DATABASE $TEST_DB_NAME OWNER $DB_USER;"

psql "$DB_URL" -f scripts/local/seed.sql