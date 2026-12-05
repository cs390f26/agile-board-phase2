Deploy local 
-------------
This document explains how to deploy the Agile Board Web App locally on your machine.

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
   - Clone the Agile Board Web App repository from GitHub in an ide or terminal using the following command `git clone https://github.com/cs390f26/agile-board-monolith.git`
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

     # Universal Database credentials (used locally and on EC2)
     DB_NAME=agile_board             # app database
     TEST_DB_NAME=agile_board_test   # database pytest uses

     # Database URLs (built from the values above, no need to change)
     DB_URL=postgresql://${DB_USER}:${DB_PASSWORD}@localhost:${DB_PORT}/${DB_NAME}
     TEST_DB_URL=postgresql://${DB_USER}:${DB_PASSWORD}@localhost:${DB_PORT}/${TEST_DB_NAME}
     ```
   - Use only letters, numbers and underscores in users and passwords, since they go inside the database URLs.
   - The EC2 section is only needed if you deploy to EC2.
6) Run the initial dev script 
   - Run `scripts/initial-dev-local.sh` to set up the virtual environment, the Postgresql user, the databases, and the demo data.
7) Run flask environment
   - Run `scripts/up-local.sh` to run the Flask server on http://127.0.0.1:8000. Every API call is shown in the terminal.
   - Press Ctrl+C to stop it.


## Run pytest
- For running tests you have to run `scripts/initial-dev-local.sh` first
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