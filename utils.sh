#!/bin/bash

# Utility script for common FastAPI microservice operations

PROJECT_ROOT="$(cd "$(dirname "$0")" && pwd)"

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${BLUE}FastAPI Microservices Utility${NC}"
echo "=============================="
echo ""

# Function to run tests
run_tests() {
    echo -e "${GREEN}🧪 Running API Tests...${NC}"
    cd "$PROJECT_ROOT"
    .venv/bin/python -m pytest tests/ -v --tb=short
}

# Function to install dependencies
install_deps() {
    echo -e "${GREEN}📦 Installing Dependencies...${NC}"
    cd "$PROJECT_ROOT"
    .venv/bin/pip install fastapi uvicorn sqlalchemy pydantic pytest httpx pytest-asyncio pytest-cov
}

# Function to create virtual environment
setup_env() {
    echo -e "${GREEN}🐍 Setting up Virtual Environment...${NC}"
    cd "$PROJECT_ROOT"
    python -m venv .venv
    source .venv/bin/activate
    pip install --upgrade pip
    install_deps
}

# Function to check service health
health_check() {
    echo -e "${GREEN}🏥 Health Check...${NC}"
    echo "Task Service (Port 8001):"
    curl -s -f http://localhost:8001/ && echo " ✅ Healthy" || echo " ❌ Not responding"
    echo "User Service (Port 8002):"
    curl -s -f http://localhost:8002/ && echo " ✅ Healthy" || echo " ❌ Not responding"
}

# Function to show API endpoints
show_endpoints() {
    echo -e "${GREEN}🔗 API Endpoints:${NC}"
    echo ""
    echo "Task Service (http://localhost:8001):"
    echo "  GET  /                    - Welcome message"
    echo "  POST /tasks/              - Create task"
    echo "  GET  /tasks/{task_id}     - Get task by ID"
    echo "  GET  /docs               - API documentation"
    echo ""
    echo "User Service (http://localhost:8002):"
    echo "  GET  /                    - Welcome message"
    echo "  POST /users/              - Create user"
    echo "  GET  /users/{user_id}     - Get user by ID"
    echo "  GET  /docs               - API documentation"
}

# Function to clean up
cleanup() {
    echo -e "${GREEN}🧹 Cleaning up...${NC}"
    cd "$PROJECT_ROOT"
    
    # Stop services
    ./start_services.sh stop 2>/dev/null
    
    # Clean up log files
    rm -f *.log
    
    # Clean up PID files
    rm -f .*.pid
    
    # Clean up test databases
    rm -f user-service/test*.db task-service/test*.db
    
    echo "✅ Cleanup completed"
}

# Function to show examples
show_examples() {
    echo -e "${GREEN}📚 API Usage Examples:${NC}"
    echo ""
    echo "Create a task:"
    echo 'curl -X POST "http://localhost:8001/tasks/" \'
    echo '  -H "Content-Type: application/json" \'
    echo '  -d '"'"'{"title": "Test Task", "description": "This is a test"}'"'"
    echo ""
    echo "Get a task:"
    echo 'curl "http://localhost:8001/tasks/1"'
    echo ""
    echo "Create a user:"
    echo 'curl -X POST "http://localhost:8002/users/" \'
    echo '  -H "Content-Type: application/json" \'
    echo '  -d '"'"'{"username": "john", "email": "john@example.com", "full_name": "John Doe"}'"'"
    echo ""
    echo "Get a user:"
    echo 'curl "http://localhost:8002/users/1"'
}

# Main menu
case "${1:-menu}" in
    "test"|"tests")
        run_tests
        ;;
    "install"|"deps")
        install_deps
        ;;
    "setup")
        setup_env
        ;;
    "health")
        health_check
        ;;
    "endpoints")
        show_endpoints
        ;;
    "examples")
        show_examples
        ;;
    "clean"|"cleanup")
        cleanup
        ;;
    "menu"|*)
        echo "Available commands:"
        echo ""
        echo "  $0 setup      - Set up virtual environment and install dependencies"
        echo "  $0 test       - Run API tests"
        echo "  $0 install    - Install Python dependencies"
        echo "  $0 health     - Check service health"
        echo "  $0 endpoints  - Show available API endpoints"
        echo "  $0 examples   - Show API usage examples"
        echo "  $0 cleanup    - Clean up logs, PIDs, and test databases"
        echo ""
        echo "Service management:"
        echo "  ./start_services.sh start    - Start both services"
        echo "  ./start_services.sh status   - Check service status"
        echo "  ./start_services.sh stop     - Stop both services"
        echo ""
        ;;
esac