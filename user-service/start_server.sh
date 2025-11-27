#!/bin/bash

# Set the working directory to user-service
cd /Users/armennovosartov/Projects/fastapi-microservice/user-service

# Set PYTHONPATH to include the current directory
export PYTHONPATH="/Users/armennovosartov/Projects/fastapi-microservice/user-service:$PYTHONPATH"

# Run uvicorn with the virtual environment Python
/Users/armennovosartov/Projects/fastapi-microservice/.venv/bin/python -m uvicorn app.main:app --reload --host 0.0.0.0 --port 8001