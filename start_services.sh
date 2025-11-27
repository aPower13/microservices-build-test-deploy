#!/bin/bash

# FastAPI Microservices Startup Script
# Starts both Task Service and User Service

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
PROJECT_ROOT="$(cd "$(dirname "$0")" && pwd)"
TASK_SERVICE_PORT=8001
USER_SERVICE_PORT=8002
VENV_PATH="$PROJECT_ROOT/.venv"
PYTHON_BIN="$VENV_PATH/bin/python"

# PID files for process management
TASK_SERVICE_PID_FILE="$PROJECT_ROOT/.task_service.pid"
USER_SERVICE_PID_FILE="$PROJECT_ROOT/.user_service.pid"

# Log files
TASK_SERVICE_LOG="$PROJECT_ROOT/task_service.log"
USER_SERVICE_LOG="$PROJECT_ROOT/user_service.log"

# Function to print colored output
print_status() {
    echo -e "${BLUE}[$(date '+%Y-%m-%d %H:%M:%S')]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[$(date '+%Y-%m-%d %H:%M:%S')]${NC} ✅ $1"
}

print_warning() {
    echo -e "${YELLOW}[$(date '+%Y-%m-%d %H:%M:%S')]${NC} ⚠️  $1"
}

print_error() {
    echo -e "${RED}[$(date '+%Y-%m-%d %H:%M:%S')]${NC} ❌ $1"
}

# Function to check if a port is in use
check_port() {
    local port=$1
    if lsof -Pi :$port -sTCP:LISTEN -t >/dev/null 2>&1; then
        return 0  # Port is in use
    else
        return 1  # Port is free
    fi
}

# Function to kill process by PID file
kill_by_pid_file() {
    local pid_file=$1
    local service_name=$2
    
    if [ -f "$pid_file" ]; then
        local pid=$(cat "$pid_file")
        if kill -0 "$pid" 2>/dev/null; then
            print_status "Stopping $service_name (PID: $pid)..."
            kill "$pid"
            sleep 2
            if kill -0 "$pid" 2>/dev/null; then
                print_warning "Force killing $service_name..."
                kill -9 "$pid"
            fi
        fi
        rm -f "$pid_file"
        print_success "$service_name stopped"
    fi
}

# Function to start a service
start_service() {
    local service_name=$1
    local service_dir=$2
    local port=$3
    local pid_file=$4
    local log_file=$5
    
    print_status "Starting $service_name on port $port..."
    
    # Check if port is already in use
    if check_port $port; then
        print_error "Port $port is already in use. Please free the port or choose a different one."
        return 1
    fi
    
    # Start the service
    cd "$PROJECT_ROOT/$service_dir"
    export PYTHONPATH="$(pwd):$PYTHONPATH"
    
    nohup $PYTHON_BIN -m uvicorn app.main:app --host 0.0.0.0 --port $port --reload > "$log_file" 2>&1 &
    local pid=$!
    
    # Save PID to file
    echo $pid > "$pid_file"
    
    # Wait a moment and check if the service started successfully
    sleep 3
    if kill -0 $pid 2>/dev/null; then
        print_success "$service_name started successfully (PID: $pid)"
        return 0
    else
        print_error "$service_name failed to start"
        rm -f "$pid_file"
        return 1
    fi
}

# Function to check service health
check_service_health() {
    local service_name=$1
    local port=$2
    local max_attempts=10
    local attempt=1
    
    print_status "Checking $service_name health..."
    
    while [ $attempt -le $max_attempts ]; do
        if curl -s -f "http://localhost:$port/" > /dev/null 2>&1; then
            print_success "$service_name is healthy and responding"
            return 0
        fi
        
        print_status "Attempt $attempt/$max_attempts: Waiting for $service_name to be ready..."
        sleep 2
        attempt=$((attempt + 1))
    done
    
    print_error "$service_name health check failed after $max_attempts attempts"
    return 1
}

# Function to show service status
show_status() {
    echo ""
    print_status "Service Status:"
    echo "=================="
    
    # Check Task Service
    if [ -f "$TASK_SERVICE_PID_FILE" ]; then
        local pid=$(cat "$TASK_SERVICE_PID_FILE")
        if kill -0 "$pid" 2>/dev/null; then
            print_success "Task Service: Running (PID: $pid, Port: $TASK_SERVICE_PORT)"
            echo "  📄 API Documentation: http://localhost:$TASK_SERVICE_PORT/docs"
            echo "  🌐 Service URL: http://localhost:$TASK_SERVICE_PORT/"
        else
            print_error "Task Service: Not running (stale PID file)"
            rm -f "$TASK_SERVICE_PID_FILE"
        fi
    else
        print_warning "Task Service: Not running"
    fi
    
    # Check User Service
    if [ -f "$USER_SERVICE_PID_FILE" ]; then
        local pid=$(cat "$USER_SERVICE_PID_FILE")
        if kill -0 "$pid" 2>/dev/null; then
            print_success "User Service: Running (PID: $pid, Port: $USER_SERVICE_PORT)"
            echo "  📄 API Documentation: http://localhost:$USER_SERVICE_PORT/docs"
            echo "  🌐 Service URL: http://localhost:$USER_SERVICE_PORT/"
        else
            print_error "User Service: Not running (stale PID file)"
            rm -f "$USER_SERVICE_PID_FILE"
        fi
    else
        print_warning "User Service: Not running"
    fi
    
    echo ""
}

# Function to stop all services
stop_services() {
    print_status "Stopping all services..."
    kill_by_pid_file "$TASK_SERVICE_PID_FILE" "Task Service"
    kill_by_pid_file "$USER_SERVICE_PID_FILE" "User Service"
    print_success "All services stopped"
}

# Function to start all services
start_services() {
    print_status "Starting FastAPI Microservices..."
    echo "==================================="
    
    # Check if virtual environment exists
    if [ ! -f "$PYTHON_BIN" ]; then
        print_error "Virtual environment not found at $VENV_PATH"
        print_error "Please run: python -m venv .venv && source .venv/bin/activate && pip install -r requirements.txt"
        exit 1
    fi
    
    # Start Task Service
    if ! start_service "Task Service" "task-service" $TASK_SERVICE_PORT "$TASK_SERVICE_PID_FILE" "$TASK_SERVICE_LOG"; then
        print_error "Failed to start Task Service"
        exit 1
    fi
    
    # Start User Service
    if ! start_service "User Service" "user-service" $USER_SERVICE_PORT "$USER_SERVICE_PID_FILE" "$USER_SERVICE_LOG"; then
        print_error "Failed to start User Service"
        stop_services  # Clean up
        exit 1
    fi
    
    # Health checks
    print_status "Performing health checks..."
    check_service_health "Task Service" $TASK_SERVICE_PORT
    check_service_health "User Service" $USER_SERVICE_PORT
    
    # Show final status
    show_status
    
    print_success "All services started successfully!"
    echo ""
    echo "📝 Logs:"
    echo "  Task Service: tail -f $TASK_SERVICE_LOG"
    echo "  User Service: tail -f $USER_SERVICE_LOG"
    echo ""
    echo "🛑 To stop services: $0 stop"
    echo "📊 To check status: $0 status"
}

# Function to restart services
restart_services() {
    print_status "Restarting all services..."
    stop_services
    sleep 2
    start_services
}

# Function to show logs
show_logs() {
    local service=$1
    
    case $service in
        "task"|"tasks")
            if [ -f "$TASK_SERVICE_LOG" ]; then
                print_status "Task Service logs:"
                tail -n 50 "$TASK_SERVICE_LOG"
            else
                print_warning "Task Service log file not found"
            fi
            ;;
        "user"|"users")
            if [ -f "$USER_SERVICE_LOG" ]; then
                print_status "User Service logs:"
                tail -n 50 "$USER_SERVICE_LOG"
            else
                print_warning "User Service log file not found"
            fi
            ;;
        *)
            print_status "All service logs:"
            echo "==================="
            echo ""
            print_status "Task Service logs (last 20 lines):"
            if [ -f "$TASK_SERVICE_LOG" ]; then
                tail -n 20 "$TASK_SERVICE_LOG"
            else
                print_warning "Task Service log file not found"
            fi
            echo ""
            print_status "User Service logs (last 20 lines):"
            if [ -f "$USER_SERVICE_LOG" ]; then
                tail -n 20 "$USER_SERVICE_LOG"
            else
                print_warning "User Service log file not found"
            fi
            ;;
    esac
}

# Function to show help
show_help() {
    echo "FastAPI Microservices Management Script"
    echo "======================================="
    echo ""
    echo "Usage: $0 [COMMAND] [OPTIONS]"
    echo ""
    echo "Commands:"
    echo "  start     Start both services"
    echo "  stop      Stop both services"
    echo "  restart   Restart both services"
    echo "  status    Show service status"
    echo "  logs      Show logs [task|user|all]"
    echo "  help      Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 start                  # Start both services"
    echo "  $0 status                 # Check service status"
    echo "  $0 logs task              # Show task service logs"
    echo "  $0 logs                   # Show all logs"
    echo "  $0 stop                   # Stop all services"
    echo ""
    echo "Services:"
    echo "  Task Service:  http://localhost:$TASK_SERVICE_PORT"
    echo "  User Service:  http://localhost:$USER_SERVICE_PORT"
}

# Main script logic
case "${1:-start}" in
    "start")
        start_services
        ;;
    "stop")
        stop_services
        ;;
    "restart")
        restart_services
        ;;
    "status")
        show_status
        ;;
    "logs")
        show_logs "${2:-all}"
        ;;
    "help"|"-h"|"--help")
        show_help
        ;;
    *)
        print_error "Unknown command: $1"
        echo ""
        show_help
        exit 1
        ;;
esac