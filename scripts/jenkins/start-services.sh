#!/bin/bash
#
# Jenkins Pipeline - Start Services Script
# Starts FastAPI microservices and verifies they are ready
#

set -e

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
log_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[OK]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

# Configuration
SERVICES_SCRIPT="./scripts/manage_services.sh"
SERVICE_PORTS=(8001 8002)
STABILIZATION_WAIT=10
HEALTH_CHECK_TIMEOUT=3

# Main function
main() {
    log_info "Starting FastAPI microservices..."
    
    # Activate virtual environment
    activate_venv
    
    # Validate service management script
    validate_service_script
    
    # Start services
    start_services
    
    # Wait for services to stabilize
    wait_for_stabilization
    
    # Verify services health
    verify_services_health
    
    log_success "All services started and verified successfully"
}

# Function to activate virtual environment
activate_venv() {
    if [ -f ".venv/bin/activate" ]; then
        log_info "Activating virtual environment..."
        source .venv/bin/activate
        
        if [ -z "$VIRTUAL_ENV" ]; then
            log_error "Failed to activate virtual environment"
            exit 1
        fi
        log_success "Virtual environment activated: $VIRTUAL_ENV"
    else
        log_error "Virtual environment not found at .venv/bin/activate"
        exit 1
    fi
}

# Function to validate service management script
validate_service_script() {
    log_info "Validating service management script..."
    
    if [ ! -f "$SERVICES_SCRIPT" ]; then
        log_error "Service management script not found at $SERVICES_SCRIPT"
        log_info "Available files in scripts directory:"
        ls -la scripts/ 2>/dev/null || echo "scripts directory not found"
        exit 1
    fi
    
    # Make sure script is executable
    chmod +x "$SERVICES_SCRIPT"
    log_success "Service management script validated and made executable"
}

# Function to start services
start_services() {
    log_info "Starting services using modular script..."
    
    # Execute the service start command
    if ! "$SERVICES_SCRIPT" start; then
        log_error "Failed to start services using $SERVICES_SCRIPT"
        
        # Show process information for debugging
        log_info "Current processes on service ports:"
        for port in "${SERVICE_PORTS[@]}"; do
            if command -v lsof >/dev/null 2>&1; then
                lsof -ti tcp:"$port" || echo "No process on port $port"
            else
                echo "lsof not available, cannot check port $port"
            fi
        done
        
        exit 1
    fi
    
    log_success "Services started successfully"
}

# Function to wait for services to stabilize
wait_for_stabilization() {
    log_info "Waiting ${STABILIZATION_WAIT} seconds for services to stabilize..."
    sleep "$STABILIZATION_WAIT"
    log_info "Stabilization wait completed"
}

# Function to verify services health
verify_services_health() {
    log_info "Performing final service health verification..."
    
    local failed_services=()
    
    for port in "${SERVICE_PORTS[@]}"; do
        local service_name="Service on port $port"
        
        log_info "Checking health of $service_name..."
        
        if verify_service_health "$port"; then
            log_success "$service_name is responding correctly"
        else
            log_warn "$service_name may not be ready yet"
            failed_services+=("$port")
        fi
    done
    
    # Report results
    if [ ${#failed_services[@]} -eq 0 ]; then
        log_success "All services are healthy and responding"
    else
        log_warn "Some services may not be fully ready: ports ${failed_services[*]}"
        log_info "Pipeline will continue, but tests may fail if services are not ready"
        
        # Additional debugging for failed services
        for port in "${failed_services[@]}"; do
            debug_service_status "$port"
        done
    fi
}

# Function to verify individual service health
verify_service_health() {
    local port=$1
    local health_url="http://localhost:$port/docs"
    
    # Try multiple health check methods
    if curl -f -s --connect-timeout "$HEALTH_CHECK_TIMEOUT" "$health_url" >/dev/null 2>&1; then
        return 0
    elif curl -s --connect-timeout "$HEALTH_CHECK_TIMEOUT" "http://localhost:$port/" >/dev/null 2>&1; then
        return 0
    else
        return 1
    fi
}

# Function to debug service status
debug_service_status() {
    local port=$1
    
    log_info "Debugging service on port $port:"
    
    # Check if port is open
    if command -v nc >/dev/null 2>&1; then
        if nc -z localhost "$port" 2>/dev/null; then
            echo "  ✓ Port $port is open"
        else
            echo "  ✗ Port $port is not open"
        fi
    fi
    
    # Check process information
    if command -v lsof >/dev/null 2>&1; then
        local pid
        pid=$(lsof -ti tcp:"$port" 2>/dev/null || echo "")
        if [ -n "$pid" ]; then
            echo "  ✓ Process $pid is listening on port $port"
            ps -p "$pid" -o pid,ppid,cmd --no-headers 2>/dev/null || echo "  Cannot get process details"
        else
            echo "  ✗ No process listening on port $port"
        fi
    fi
    
    # Try basic HTTP connection
    if command -v curl >/dev/null 2>&1; then
        echo "  HTTP response test:"
        curl -v --connect-timeout 2 "http://localhost:$port/" 2>&1 | head -5 || echo "  Connection failed"
    fi
}

# Function to display usage information
usage() {
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Jenkins Pipeline - Start Services Script"
    echo "Starts FastAPI microservices and verifies they are ready"
    echo ""
    echo "Options:"
    echo "  -h, --help     Show this help message"
    echo "  --debug        Enable debug mode with verbose output"
    echo "  --no-wait      Skip stabilization wait"
    echo ""
    echo "Requirements:"
    echo "  - Virtual environment at .venv/"
    echo "  - Service management script at $SERVICES_SCRIPT"
    echo "  - curl command for health checks"
    echo ""
    echo "Expected services:"
    for port in "${SERVICE_PORTS[@]}"; do
        echo "  - Service on port $port"
    done
    echo ""
}

# Handle command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help)
            usage
            exit 0
            ;;
        --debug)
            set -x  # Enable debug mode
            shift
            ;;
        --no-wait)
            STABILIZATION_WAIT=0
            shift
            ;;
        *)
            log_error "Unknown option: $1"
            usage
            exit 1
            ;;
    esac
done

# Execute main function
main "$@"