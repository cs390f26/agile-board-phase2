#!/bin/bash

source .env

brew services start $LOCAL_PG
python3 -m http.server 8080 -d ui &
trap "kill $!" EXIT
PYTHONPATH=src .venv/bin/flask --app "agile_board.app:create_app" run --debug --port $FLASK_PORT