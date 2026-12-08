import os
from unittest.mock import patch

import psycopg

from agile_board.agile_board import InvalidInputError, NotFoundError
from agile_board.app import get_db_url


def test_summary_json_uses_agile_board(client):
    fake_summary = [{"personId": 1, "name": "Liam", "tasks": []}]
    with patch("agile_board.app.AgileBoard") as mock_board:
        mock_board.return_value.get_summary.return_value = fake_summary
        response = client.get("/api/summary_json")

    assert response.status_code == 200
    assert response.get_json() == fake_summary


def test_create_task_returns_201(client):
    fake_task = {"taskId": 1, "title": "New task", "status": "backlog", "personId": None}
    with patch("agile_board.app.AgileBoard") as mock_board:
        mock_board.return_value.create_task.return_value = fake_task
        response = client.post("/api/task/", json={"title": "New task"})

    assert response.status_code == 201
    assert response.get_json() == fake_task
    mock_board.return_value.create_task.assert_called_once_with("New task")


def test_create_task_invalid_returns_400(client):
    with patch("agile_board.app.AgileBoard") as mock_board:
        mock_board.return_value.create_task.side_effect = InvalidInputError("title is required")
        response = client.post("/api/task/", json={})

    assert response.status_code == 400
    assert response.get_json() == {"error": "title is required"}


def test_assign_task(client):
    with patch("agile_board.app.AgileBoard") as mock_board:
        mock_board.return_value.assign_task.return_value = {"taskId": 3, "personId": 2}
        response = client.post("/api/task/3/assign", json={"person_id": "2"})

    assert response.status_code == 200
    mock_board.return_value.assign_task.assert_called_once_with(3, 2)


def test_assign_task_missing_person_returns_400(client):
    with patch("agile_board.app.AgileBoard"):
        response = client.post("/api/task/3/assign", json={})

    assert response.status_code == 400


def test_assign_task_not_found_returns_404(client):
    with patch("agile_board.app.AgileBoard") as mock_board:
        mock_board.return_value.assign_task.side_effect = NotFoundError("task 3 not found")
        response = client.post("/api/task/3/assign", json={"person_id": 2})

    assert response.status_code == 404


def test_move_task_in_progress(client):
    with patch("agile_board.app.AgileBoard") as mock_board:
        mock_board.return_value.move_task.return_value = {"taskId": 3, "status": "inprogress"}
        response = client.post("/api/task/3/1/inprogress")

    assert response.status_code == 200
    mock_board.return_value.move_task.assert_called_once_with(3, "inprogress")


def test_move_task_done(client):
    with patch("agile_board.app.AgileBoard") as mock_board:
        mock_board.return_value.move_task.return_value = {"taskId": 3, "status": "done"}
        response = client.post("/api/task/3/1/done")

    assert response.status_code == 200
    mock_board.return_value.move_task.assert_called_once_with(3, "done")


def test_create_person_returns_201(client):
    with patch("agile_board.app.AgileBoard") as mock_board:
        mock_board.return_value.create_person.return_value = {"personId": 4, "name": "Jamell"}
        response = client.post("/api/people", json={"name": "Jamell"})

    assert response.status_code == 201
    mock_board.return_value.create_person.assert_called_once_with("Jamell")


def test_create_person_missing_name_returns_400(client):
    with patch("agile_board.app.AgileBoard") as mock_board:
        mock_board.return_value.create_person.side_effect = InvalidInputError("name is required")
        response = client.post("/api/people", json={})

    assert response.status_code == 400


def test_get_db_url_uses_env_locally():
    with patch.dict(os.environ, {"DB_URL": "postgresql://localhost/agile_board"}, clear=True):
        assert get_db_url() == "postgresql://localhost/agile_board"


def test_get_db_url_reads_secret_in_production():
    env = {"DB_SECRET_ID": "my-secret", "DB_HOST": "db.example.com", "DB_NAME": "agile_board"}
    secret = {"SecretString": '{"username": "app_user", "password": "p@ss word"}'}
    with patch.dict(os.environ, env, clear=True), patch("agile_board.app.boto3.client") as mock_client:
        mock_client.return_value.get_secret_value.return_value = secret
        url = get_db_url()

    mock_client.return_value.get_secret_value.assert_called_once_with(SecretId="my-secret")
    assert "host=db.example.com" in url
    assert "dbname=agile_board" in url
    assert "user=app_user" in url
    assert "password='p@ss word'" in url


def test_health_ok(client):
    response = client.get("/health")

    assert response.status_code == 200
    assert response.get_json() == {"status": "ok"}


def test_health_unavailable_when_database_down(client):
    client.application.pool.connection.side_effect = psycopg.OperationalError("connection refused")
    response = client.get("/health")

    assert response.status_code == 503
    assert response.get_json() == {"status": "unavailable"}
