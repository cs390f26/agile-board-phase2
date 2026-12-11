#!/bin/bash

DB_NAME=agile_board
TEST_DB_NAME=agile_board_test

psql postgres -c "DROP DATABASE IF EXISTS $DB_NAME;"
psql postgres -c "DROP DATABASE IF EXISTS $TEST_DB_NAME;"