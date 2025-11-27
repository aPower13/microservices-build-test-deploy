#!/bin/bash
# Service Management Script for FastAPI Microservices
# Handles starting, stopping, and health checking of services

set -e

# Service configuration
USER_SERVICE_PORT=8002
TASK_SERVICE_PORT=8001

start_services() {
    echo "[SERVICES] Starting FastAPI microservices..."
    
    # Kill any existing processes on service ports
    echo "[SERVICES] Cleaning up existing processes..."
    if command -v lsof >/dev/null 2>&1; then
        lsof -ti tcp:$TASK_SERVICE_PORT | xargs kill -9 2>/dev/null || true
        lsof -ti tcp:$USER_SERVICE_PORT | xargs kill -9 2>/dev/null || true
        echo "[SERVICES] Used lsof for port cleanup"
    else
        echo "[SERVICES] lsof not available, using alternative cleanup"
        pkill -f "uvicorn.*app.main:app" 2>/dev/null || true
    fi
    
    # Verify service directories exist
    for service in "user-service" "task-service"; do
        if [ ! -d "$service" ]; then
            echo "[ERROR] $service directory not found!"
            ls -la
            exit 1
        fi
        if [ ! -f "$service/app/main.py" ]; then
            echo "[ERROR] app/main.py not found in $service!"
            ls -la $service/app/
            exit 1
        fi
    done
    
    # Start user service
    echo "[USER SERVICE] Starting on port $USER_SERVICE_PORT..."
    cd user-service
    nohup python -m uvicorn app.main:app --host 0.0.0.0 --port $USER_SERVICE_PORT > ../user_service.log 2>&1 &
    USER_PID=$!
    echo $USER_PID > ../user_service.pid
    echo "[USER SERVICE] Started with PID: $USER_PID"
    cd ..
    
    # Start task service  
    echo "[TASK SERVICE] Starting on port $TASK_SERVICE_PORT..."
    cd task-service
    nohup python -m uvicorn app.main:app --host 0.0.0.0 --port $TASK_SERVICE_PORT > ../task_service.log 2>&1 &
    TASK_PID=$!
    echo $TASK_PID > ../task_service.pid
    echo "[TASK SERVICE] Started with PID: $TASK_PID"
    cd ..
    
        # Wait for services to be ready
        echo "[HEALTH CHECK] Waiting for services to start..."
        sleep 15  # Increased wait time for service startup    # Health check services
    health_check_services
}

health_check_services() {
    echo "[HEALTH CHECK] Verifying service availability..."
    
    # Health check user service
    for i in {1..5}; do
        if command -v curl >/dev/null 2>&1; then
            if curl -f -s --connect-timeout 2 http://localhost:$USER_SERVICE_PORT/docs > /dev/null 2>&1; then
                echo "[OK] User service is responding"
                break
            fi
        elif command -v wget >/dev/null 2>&1; then
            if wget -q --timeout=2 --tries=1 -O /dev/null http://localhost:$USER_SERVICE_PORT/docs 2>/dev/null; then
                echo "[OK] User service is responding"
                break
            fi
        else
            echo "[HEALTH CHECK] No curl/wget available, checking process..."
            if [ -f "user_service.pid" ] && kill -0 $(cat user_service.pid) 2>/dev/null; then
                echo "[OK] User service process is running"
                break
            fi
        fi
        echo "[WAIT] User service not ready, attempt $i/5..."
        sleep 3
    done
    
    # Health check task service
    for i in {1..5}; do
        if command -v curl >/dev/null 2>&1; then
            if curl -f -s --connect-timeout 2 http://localhost:$TASK_SERVICE_PORT/docs > /dev/null 2>&1; then
                echo "[OK] Task service is responding"
                break
            fi
        elif command -v wget >/dev/null 2>&1; then
            if wget -q --timeout=2 --tries=1 -O /dev/null http://localhost:$TASK_SERVICE_PORT/docs 2>/dev/null; then
                echo "[OK] Task service is responding"
                break
            fi
        else
            echo "[HEALTH CHECK] No curl/wget available, checking process..."
            if [ -f "task_service.pid" ] && kill -0 $(cat task_service.pid) 2>/dev/null; then
                echo "[OK] Task service process is running"
                break
            fi
        fi
        echo "[WAIT] Task service not ready, attempt $i/5..."
        sleep 3
    done
    
    # Final verification
    echo "[VERIFICATION] Final service status check..."
    
    # Check user service process
    if [ -f "user_service.pid" ]; then
        USER_PID=$(cat user_service.pid)
        if kill -0 $USER_PID 2>/dev/null; then
            echo "[OK] User service process ($USER_PID) is running"
        else
            echo "[ERROR] User service process ($USER_PID) is not running!"
            echo "[DEBUG] User service log:"
            cat user_service.log 2>/dev/null || echo "No user service log found"
            exit 1
        fi
    else
        echo "[ERROR] User service PID file not found!"
        exit 1
    fi
    
    # Check task service process  
    if [ -f "task_service.pid" ]; then
        TASK_PID=$(cat task_service.pid)
        if kill -0 $TASK_PID 2>/dev/null; then
            echo "[OK] Task service process ($TASK_PID) is running"
        else
            echo "[ERROR] Task service process ($TASK_PID) is not running!"
            echo "[DEBUG] Task service log:"
            cat task_service.log 2>/dev/null || echo "No task service log found"
            exit 1
        fi
    else
        echo "[ERROR] Task service PID file not found!"
        exit 1
    fi
    
    echo "[OK] All services are ready and verified"
    
    # Final status summary
    echo "[SUMMARY] Service Status:"
    echo "[SUMMARY] - User Service: PID $(cat user_service.pid 2>/dev/null || echo 'N/A') on port $USER_SERVICE_PORT"
    echo "[SUMMARY] - Task Service: PID $(cat task_service.pid 2>/dev/null || echo 'N/A') on port $TASK_SERVICE_PORT"
    
    # Show running uvicorn processes
    echo "[SUMMARY] Running uvicorn processes:"
    ps aux | grep uvicorn | grep -v grep || echo "[SUMMARY] No uvicorn processes found"
}

stop_services() {
    echo "[CLEANUP] Stopping services..."
    
    # Stop services gracefully
    if [ -f "user_service.pid" ]; then
        PID=$(cat user_service.pid)
        if [ ! -z "$PID" ] && kill -0 $PID 2>/dev/null; then
            echo "[CLEANUP] Stopping user service (PID: $PID)"
            kill $PID
            sleep 2
            kill -0 $PID 2>/dev/null && kill -9 $PID
        fi
        rm -f user_service.pid
    fi
    
    if [ -f "task_service.pid" ]; then
        PID=$(cat task_service.pid)
        if [ ! -z "$PID" ] && kill -0 $PID 2>/dev/null; then
            echo "[CLEANUP] Stopping task service (PID: $PID)"
            kill $PID
            sleep 2
            kill -0 $PID 2>/dev/null && kill -9 $PID
        fi
        rm -f task_service.pid
    fi
    
    # Kill any processes on service ports
    if command -v lsof >/dev/null 2>&1; then
        lsof -ti tcp:$TASK_SERVICE_PORT | xargs kill -9 2>/dev/null || true
        lsof -ti tcp:$USER_SERVICE_PORT | xargs kill -9 2>/dev/null || true
        echo "[CLEANUP] Used lsof to clean up port processes"
    else
        echo "[CLEANUP] lsof not available, skipping port cleanup"
        if command -v netstat >/dev/null 2>&1; then
            echo "[CLEANUP] Using netstat for port cleanup"
            netstat -tulpn 2>/dev/null | grep :800[12] | awk '{print $7}' | cut -d'/' -f1 | xargs kill -9 2>/dev/null || true
        fi
    fi
    
    echo "[OK] Services stopped"
}

# Main execution
case "${1:-start}" in
    start)
        start_services
        ;;
    stop)
        stop_services
        ;;
    restart)
        stop_services
        sleep 2
        start_services
        ;;
    health-check)
        health_check_services
        ;;
    *)
        echo "Usage: $0 {start|stop|restart|health-check}"
        exit 1
        ;;
esac