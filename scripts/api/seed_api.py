import json
import os
import sys
import urllib.request


def request_json(base_url: str, method: str, path: str, payload: dict | None = None):
    data = json.dumps(payload).encode("utf-8") if payload is not None else None
    headers = {"Content-Type": "application/json"} if data else {}
    req = urllib.request.Request(f"{base_url}{path}", data=data, headers=headers, method=method)
    with urllib.request.urlopen(req) as resp:
        return json.loads(resp.read().decode("utf-8"))


def seed(base_url: str):
    summary = request_json(base_url, "GET", "/api/summary_json")
    if any(entry.get("personId") is not None for entry in summary):
        print("Database already has people; skipping seed.")
        return

    people = {}
    for name in ["Jordan Ellis", "Priya Shah", "Noah Park"]:
        person = request_json(base_url, "POST", "/api/people", {"name": name})
        people[name] = person["personId"]

    tasks = [
        ("Design database schema", "done", "Jordan Ellis"),
        ("Implement summary API endpoint", "inprogress", "Jordan Ellis"),
        ("Add task assignment endpoint", "backlog", "Jordan Ellis"),
        ("Build manager board layout", "done", "Priya Shah"),
        ("Style engineer view cards", "inprogress", "Priya Shah"),
        ("Make board responsive on mobile", "backlog", "Priya Shah"),
        ("Set up CI pipeline", "done", "Noah Park"),
        ("Configure EC2 deployment", "done", "Noah Park"),
        ("Write pytest coverage for db layer", "inprogress", "Noah Park"),
        ("Write API documentation", "backlog", None),
        ("Add task due dates", "backlog", None),
        ("Plan sprint 3 demo", "backlog", None),
    ]

    for title, status, engineer in tasks:
        task = request_json(base_url, "POST", "/api/task/", {"title": title})
        task_id = task["taskId"]
        if engineer:
            person_id = people[engineer]
            request_json(base_url, "POST", f"/api/task/{task_id}/assign", {"person_id": person_id})
            if status in ("inprogress", "done"):
                request_json(base_url, "POST", f"/api/task/{task_id}/{person_id}/{status}")

    print("Seeded 3 engineers and 12 tasks via API.")


if __name__ == "__main__":
    api_base = (sys.argv[1] if len(sys.argv) > 1 else os.getenv("API_BASE", "http://localhost:5000")).rstrip("/")
    seed(api_base)
