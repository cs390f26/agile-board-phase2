import atexit
import json
import os

import boto3
import psycopg
from dotenv import load_dotenv
from flask import Flask, current_app, request
from flask import g as req_cache
from flask_cors import CORS
from psycopg.conninfo import make_conninfo
from psycopg_pool import ConnectionPool

from agile_board import db
from agile_board.agile_board import AgileBoard, InvalidInputError, NotFoundError


def get_db():
    if "db_conn" not in req_cache:
        req_cache.db_conn = current_app.pool.getconn()
    return req_cache.db_conn


def close_db(exc=None):
    conn = req_cache.pop("db_conn", None)
    if conn is not None:
        current_app.pool.putconn(conn)


def get_db_url():
    # Production sets DB_SECRET_ID: the username and password are loaded from Secrets Manager, never written to disk.
    # Local development sets DB_URL in .env instead.
    secret_id = os.getenv("DB_SECRET_ID")
    if not secret_id:
        return os.getenv("DB_URL")

    client = boto3.client("secretsmanager", region_name=os.getenv("AWS_REGION", "us-east-1"))
    secret = json.loads(client.get_secret_value(SecretId=secret_id)["SecretString"])
    return make_conninfo(
        host=os.getenv("DB_HOST"),
        port=os.getenv("DB_PORT", "5432"),
        dbname=os.getenv("DB_NAME"),
        user=secret["username"],
        password=secret["password"],
    )


def create_app():
    app = Flask(__name__)
    # The pages come from a different origin (S3, or a local static server), so allow them to call the API
    CORS(app)
    load_dotenv()

    DB_URL = get_db_url()
    if not DB_URL:
        raise RuntimeError("Environment Error: set DB_URL, or DB_SECRET_ID for production")

    app.pool = ConnectionPool(conninfo=DB_URL, open=True)

    with app.pool.connection() as conn:
        db.init_db(conn)

    app.teardown_appcontext(close_db)
    atexit.register(app.pool.close)

    # The load balancer and Auto Scaling call this. 200 means this instance can reach the database.
    # 503 means it cannot, so the load balancer stops sending it traffic and Auto Scaling replaces it.
    @app.route("/health", methods=(["GET"]))
    def health():
        try:
            with current_app.pool.connection(timeout=3) as conn:
                conn.execute("SELECT 1")
        except psycopg.Error:
            return {"status": "unavailable"}, 503
        return {"status": "ok"}, 200

    @app.route("/api/summary_json", methods=(["GET"]))
    def whole_summary():
        return AgileBoard(get_db()).get_summary()

    @app.route("/api/people/<person_id>/tasks", methods=(["GET"]))
    def engineer_summary(person_id):
        return AgileBoard(get_db()).get_engineer_tasks(person_id)

    @app.route("/api/task/", methods=(["POST"]))
    def create_task():
        body = request.get_json(silent=True) or {}
        return AgileBoard(get_db()).create_task(body.get("title")), 201

    @app.route("/api/task/<int:task_id>/assign", methods=(["POST"]))
    def assign_task(task_id):
        body = request.get_json(silent=True) or {}
        try:
            person_id = int(body.get("person_id"))
        except (TypeError, ValueError):
            raise InvalidInputError("person_id must be an integer")
        return AgileBoard(get_db()).assign_task(task_id, person_id)

    @app.route("/api/task/<int:task_id>/<int:person_id>/inprogress", methods=(["POST"]))
    def update_task_in_progress(task_id, person_id):
        return AgileBoard(get_db()).move_task(task_id, "inprogress")

    @app.route("/api/task/<int:task_id>/<int:person_id>/done", methods=(["POST"]))
    def update_task_done(task_id, person_id):
        return AgileBoard(get_db()).move_task(task_id, "done")

    @app.route("/api/people", methods=(["POST"]))
    def create_person():
        body = request.get_json(silent=True) or {}
        return AgileBoard(get_db()).create_person(body.get("name")), 201

    @app.errorhandler(InvalidInputError)
    def handle_invalid_input(err):
        return {"error": str(err)}, 400

    @app.errorhandler(NotFoundError)
    def handle_not_found(err):
        return {"error": str(err)}, 404

    return app
