#!/bin/bash

# Script to start the User Service FastAPI application

# Change to the user-service directory
cd "$(dirname "$0")"

# Set up the Python path
export PYTHONPATH="$(pwd):$PYTHONPATH"

# Start the FastAPI application with uvicorn
exec ../.venv/bin/python -m uvicorn app.main:app --reload --host 0.0.0.0 --port 8002