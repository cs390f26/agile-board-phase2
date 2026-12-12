Development
-------------
This document explains how to set up and run the Agile Board Web App on your laptop. The pages and the Flask API run as two separate local servers, the same way they are split in AWS (pages in S3, API behind the load balancer).

1) Install Python and pip
   - Follow the instructions on the official Python website to install Python and pip. 
   - [Python Website](https://www.python.org/)
2) Install git 
   - Follow the instructions on the official git website to install git.
   - [git Website](https://git-scm.com/install/)
3) Install postgresql via brew 
   - Make sure brew is installed on your machine `brew --version` or visit [Brew Website](https://brew.sh/) for more installation instructions.
   - Download Postgresql using `brew install postgresql@16` or visit [Postgresql Website](https://wiki.postgresql.org/wiki/Homebrew) for more installation instructions.
   - Start Postgresql server `brew services start postgresql@16` or `brew services run postgresql@16` to not have it restart on boot time.
4) Clone the repository
   - Clone the Agile Board Web App repository from GitHub in an ide or terminal using the following command `git clone https://github.com/cs390f26/agile-board-phase2.git`
   - Run every script below from the root of the repo, since they read `.env` from there.
5) Create env file
   - Create a `.env` file at the root of the repo with these variables, and replace each CHANGEME with your own value:
     ```dotenv
     # Config
     LOCAL_PG=postgresql@16
     FLASK_PORT=8000                 
     DB_PORT=5432                   

     # Local Database credentials
     DB_USER=CHANGEME                
     DB_PASSWORD=CHANGEME         

     # Database names
     DB_NAME=agile_board             # app database
     TEST_DB_NAME=agile_board_test   # database pytest uses

     # Database URLs (built from the values above, no need to change)
     DB_URL=postgresql://${DB_USER}:${DB_PASSWORD}@localhost:${DB_PORT}/${DB_NAME}
     TEST_DB_URL=postgresql://${DB_USER}:${DB_PASSWORD}@localhost:${DB_PORT}/${TEST_DB_NAME}
     ```
   - Use only letters, numbers and underscores in users and passwords, since they go inside the database URLs.
   - In production none of this file is used. The instances get the database address and the Secrets Manager secret from the CloudFormation template instead, see [Deploy](deploy.md).
6) Run the initial dev script 
   - Run `scripts/local/initial-dev-local.sh` to set up the virtual environment, the Postgresql user, the databases, and the demo data.
7) Run the pages and the API
   - Run `scripts/local/up-local.sh`. It starts Postgresql and two servers:
     - The pages (HTML, CSS, JS from `ui/`) on http://localhost:8080. Open this one in your browser.
     - The Flask API on http://localhost:8000 (`FLASK_PORT`). Every API call is shown in the terminal.
   - The pages find the API through `ui/config.js`, which points at http://localhost:8000. If you change `FLASK_PORT`, change `config.js` to match.
   - Press Ctrl+C to stop both servers.

## Load or reset data
- Load the demo data: `scripts/local/initial-dev-local.sh` already loads `scripts/local/seed.sql` (3 engineers and their tasks).
- Load it through the API instead: with the API running, `python3 scripts/api/seed_api.py http://localhost:8000`. It skips seeding if anyone is already in the database.
- Reset: `scripts/local/drop-tables-local.sh` deletes the app and test databases. Run `scripts/local/initial-dev-local.sh` afterwards to create them again with the demo data.

## Run pytest
- For running tests you have to run `scripts/local/initial-dev-local.sh` first
- `.venv/bin/pytest` - runs the tests in the test folder

## Commands For Postgresql 
   - `psql postgres` - Connect to the postgresql database.
   - `create database <database_name>` - Create a new database.
   - `drop database <database_name>` - Delete a database.
   - `psql -c "SHOW port;"` - Show the port that postgresql is running on.
   - `\c database_name` - Connect to a specific database.
   - `\q` - Exit the postgresql command line interface.
   - `\dt` - List all tables in the current database (must be connected to a database).
   - `\l` - list all databases.

## Commands For Ruff Linter 
   - `.venv/bin/ruff check src tests` - Run the ruff linter.
   - `.venv/bin/ruff format .` - Format the code using ruff.