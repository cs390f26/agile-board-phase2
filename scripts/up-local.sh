#!/bin/bash

source .env

brew services start $LOCAL_PG
PYTHONPATH=src .venv/bin/flask --app "agile_board.app:create_app" run --debug --port $FLASK_PORT