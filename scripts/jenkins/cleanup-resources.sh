#!/bin/bash
#
# Jenkins Pipeline - Cleanup Resources Script
# Cleans up services, processes, and temporary resources after pipeline execution
#

# Use relaxed error handling for cleanup operations - we want to continue even if some cleanup fails
set -u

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
SERVICE_PORTS=(8001 8002)
SERVICE_SCRIPT="./scripts/manage_services.sh"
TEMP_DIRS=(
    "*.tmp"
    "*.log"
    "__pycache__"
    "*.pyc"
    ".pytest_cache"
)

# Main function
main() {
    log_info "Cleaning up resources after pipeline execution..."
    
    local cleanup_errors=0
    
    # Stop services using modular script
    if ! stop_services_modular; then
        log_warn "Service stop had issues, continuing with remaining cleanup..."
        ((cleanup_errors++))
    fi
    
    # Fallback cleanup for any remaining processes
    if ! cleanup_remaining_processes; then
        log_warn "Process cleanup had issues, continuing with remaining cleanup..."
        ((cleanup_errors++))
    fi
    
    # Clean temporary files and directories
    if ! cleanup_temp_files; then
        log_warn "File cleanup had issues, continuing with remaining cleanup..."
        ((cleanup_errors++))
    fi
    
    # Verify cleanup completion
    verify_cleanup || true  # Don't fail on verification issues
    
    if [ "$cleanup_errors" -eq 0 ]; then
        log_success "Resource cleanup completed successfully"
    else
        log_warn "Resource cleanup completed with $cleanup_errors warnings"
        log_info "This is normal for cleanup operations and does not indicate a problem"
    fi
    
    return 0  # Always return success for cleanup
}

# Function to stop services using modular script
stop_services_modular() {
    log_info "Stopping services using modular script..."
    
    if [ -f "$SERVICE_SCRIPT" ]; then
        log_info "Using service management script: $SERVICE_SCRIPT"
        
        # Make sure script is executable
        chmod +x "$SERVICE_SCRIPT"
        
        # Stop services
        if "$SERVICE_SCRIPT" stop 2>/dev/null; then
            log_success "Services stopped successfully using modular script"
        else
            log_warn "Service management script reported issues, continuing with fallback cleanup"
        fi
    else
        log_warn "Service management script not found at $SERVICE_SCRIPT"
        log_info "Available files in scripts directory:"
        ls -la scripts/ 2>/dev/null || log_info "scripts directory not found"
        log_info "Proceeding with fallback cleanup methods"
    fi
    
    return 0  # Always return success for cleanup
}

# Function to cleanup remaining processes
cleanup_remaining_processes() {
    log_info "Performing fallback cleanup for any remaining processes..."
    
    # Kill uvicorn processes by name
    cleanup_uvicorn_processes || true
    
    # Kill processes by port
    cleanup_port_processes || true
    
    # Additional process cleanup
    cleanup_python_processes || true
    
    return 0  # Always return success for cleanup
}

# Function to cleanup uvicorn processes
cleanup_uvicorn_processes() {
    log_info "Cleaning up uvicorn processes..."
    
    # Find and kill uvicorn processes
    local uvicorn_pids
    uvicorn_pids=$(pgrep -f "uvicorn.*app.main:app" 2>/dev/null || true)
    
    if [ -n "$uvicorn_pids" ]; then
        log_info "Found uvicorn processes: $uvicorn_pids"
        
        # Try graceful termination first
        for pid in $uvicorn_pids; do
            if kill "$pid" 2>/dev/null; then
                log_info "Sent TERM signal to uvicorn process $pid"
            fi
        done
        
        # Wait a bit for graceful shutdown
        sleep 3
        
        # Force kill if still running
        for pid in $uvicorn_pids; do
            if kill -0 "$pid" 2>/dev/null; then
                if kill -9 "$pid" 2>/dev/null; then
                    log_warn "Force killed uvicorn process $pid"
                fi
            else
                log_success "Uvicorn process $pid terminated gracefully"
            fi
        done
    else
        log_info "No uvicorn processes found"
    fi
}

# Function to cleanup port processes
cleanup_port_processes() {
    log_info "Cleaning up processes on service ports..."
    
    for port in "${SERVICE_PORTS[@]}"; do
        cleanup_port_process "$port"
    done
}

# Function to cleanup individual port process
cleanup_port_process() {
    local port="$1"
    
    log_info "Cleaning up processes on port $port..."
    
    if command -v lsof >/dev/null 2>&1; then
        local port_pids
        port_pids=$(lsof -ti tcp:"$port" 2>/dev/null || true)
        
        if [ -n "$port_pids" ]; then
            log_info "Found processes on port $port: $port_pids"
            
            for pid in $port_pids; do
                # Get process info for logging
                local process_info
                process_info=$(ps -p "$pid" -o pid,ppid,cmd --no-headers 2>/dev/null || echo "Unknown process")
                log_info "Terminating process on port $port: $process_info"
                
                # Try graceful termination first
                if kill "$pid" 2>/dev/null; then
                    log_info "Sent TERM signal to process $pid"
                    
                    # Wait a bit for graceful shutdown
                    sleep 2
                    
                    # Force kill if still running
                    if kill -0 "$pid" 2>/dev/null; then
                        if kill -9 "$pid" 2>/dev/null; then
                            log_warn "Force killed process $pid on port $port"
                        fi
                    else
                        log_success "Process $pid on port $port terminated gracefully"
                    fi
                fi
            done
        else
            log_info "No processes found on port $port"
        fi
    else
        log_warn "lsof not available, cannot check port $port specifically"
    fi
}

# Function to cleanup Python processes
cleanup_python_processes() {
    log_info "Cleaning up related Python processes..."
    
    # Find Python processes related to the project
    local python_pids
    python_pids=$(pgrep -f "python.*app" 2>/dev/null || true)
    
    if [ -n "$python_pids" ]; then
        log_info "Found related Python processes: $python_pids"
        
        for pid in $python_pids; do
            # Check if process is still our project-related process
            local cmd
            cmd=$(ps -p "$pid" -o cmd --no-headers 2>/dev/null || true)
            
            if echo "$cmd" | grep -q "app\|fastapi\|uvicorn"; then
                log_info "Terminating project-related Python process $pid: $cmd"
                
                if kill "$pid" 2>/dev/null; then
                    sleep 1
                    
                    if kill -0 "$pid" 2>/dev/null; then
                        kill -9 "$pid" 2>/dev/null || true
                        log_warn "Force killed Python process $pid"
                    else
                        log_success "Python process $pid terminated gracefully"
                    fi
                fi
            fi
        done
    else
        log_info "No project-related Python processes found"
    fi
}

# Function to cleanup temporary files
cleanup_temp_files() {
    log_info "Cleaning up temporary files and directories..."
    
    local cleanup_count=0
    
    for pattern in "${TEMP_DIRS[@]}"; do
        log_info "Cleaning pattern: $pattern"
        
        # Find and remove matching files/directories
        while IFS= read -r -d '' item; do
            if [ -e "$item" ]; then
                log_info "Removing: $item"
                rm -rf "$item" 2>/dev/null || log_warn "Failed to remove: $item"
                ((cleanup_count++))
            fi
        done < <(find . -name "$pattern" -print0 2>/dev/null)
    done
    
    # Clean up specific temporary files
    cleanup_specific_files || true
    
    # Clean up old test reports to prevent accumulation
    cleanup_old_test_reports || true
    
    log_success "Cleaned up $cleanup_count temporary items"
    return 0  # Always return success for cleanup
}

# Function to cleanup specific files
cleanup_specific_files() {
    local specific_files=(
        "user_service.pid"
        "task_service.pid"
        "simple_allure_test.py"
        "*.coverage"
        "coverage.xml"
        ".coverage.*"
        "test_*.log"
        "locust_*.log"
    )
    
    for pattern in "${specific_files[@]}"; do
        # Use find for pattern matching to avoid shell globbing issues
        if [[ "$pattern" == *.* || "$pattern" == *\** ]]; then
            # Pattern with wildcards - use find
            find . -maxdepth 1 -name "$pattern" -type f 2>/dev/null | while read -r file; do
                if [ -f "$file" ]; then
                    log_info "Removing specific file: $file"
                    rm -f "$file" 2>/dev/null || log_warn "Failed to remove: $file"
                fi
            done
        else
            # Exact filename
            if [ -f "$pattern" ]; then
                log_info "Removing specific file: $pattern"
                rm -f "$pattern" 2>/dev/null || log_warn "Failed to remove: $pattern"
            fi
        fi
    done
}

# Function to cleanup old test reports
cleanup_old_test_reports() {
    log_info "Cleaning up old/deprecated test reports to prevent accumulation..."
    
    # Only remove specific old/deprecated report names, not the current ones
    local old_report_files=(
        "test-reports/comprehensive_report.html"
        "test-reports/comprehensive_test_report.html"
        "test-reports/comprehensive_test_report_robust.html"
        "test-reports/comprehensive_test_report_download.html"
        "test-reports/comprehensive_test_report_original.html"
        "test-reports/locust_static_report.html"
        "test-reports/comprehensive_test_results_stats.csv"
    )
    
    local cleaned_count=0
    
    for file in "${old_report_files[@]}"; do
        if [ -f "$file" ]; then
            log_info "Removing deprecated test report: $file"
            rm -f "$file" 2>/dev/null || log_warn "Failed to remove: $file"
            ((cleaned_count++))
        fi
    done
    
    # Clean up old load test result directories (keep only last 5)
    if [ -d "load_test_results" ]; then
        local old_dirs=$(ls -1t load_test_results/ 2>/dev/null | tail -n +6)
        if [ -n "$old_dirs" ]; then
            echo "$old_dirs" | while read -r dir; do
                if [ -d "load_test_results/$dir" ]; then
                    log_info "Removing old load test directory: load_test_results/$dir"
                    rm -rf "load_test_results/$dir" 2>/dev/null
                    ((cleaned_count++))
                fi
            done
        fi
    fi
    
    if [ "$cleaned_count" -gt 0 ]; then
        log_success "Cleaned up $cleaned_count deprecated/old items"
    else
        log_info "No deprecated test reports found to clean up"
    fi
}

# Function to verify cleanup completion
verify_cleanup() {
    log_info "Verifying cleanup completion..."
    
    local issues=0
    
    # Check if services are still running
    for port in "${SERVICE_PORTS[@]}"; do
        if command -v lsof >/dev/null 2>&1; then
            if lsof -ti tcp:"$port" >/dev/null 2>&1; then
                log_warn "Process still running on port $port"
                ((issues++))
            else
                log_success "Port $port is clear"
            fi
        fi
    done
    
    # Check for uvicorn processes
    local uvicorn_count
    uvicorn_count=$(pgrep -f "uvicorn" 2>/dev/null | wc -l)
    
    if [ "$uvicorn_count" -gt 0 ]; then
        log_warn "$uvicorn_count uvicorn processes still running"
        ((issues++))
    else
        log_success "No uvicorn processes remaining"
    fi
    
    # Summary
    if [ "$issues" -eq 0 ]; then
        log_success "Cleanup verification passed - no issues found"
    else
        log_warn "Cleanup verification found $issues potential issues"
        log_info "Some processes may still be running, but this is not necessarily problematic"
    fi
}

# Function to display cleanup status
show_cleanup_status() {
    log_info "Current system status after cleanup:"
    
    # Show processes on service ports
    log_info "Processes on service ports:"
    for port in "${SERVICE_PORTS[@]}"; do
        if command -v lsof >/dev/null 2>&1; then
            local port_processes
            port_processes=$(lsof -ti tcp:"$port" 2>/dev/null | wc -l)
            log_info "  Port $port: $port_processes processes"
        fi
    done
    
    # Show uvicorn processes
    local uvicorn_processes
    uvicorn_processes=$(pgrep -f "uvicorn" 2>/dev/null | wc -l)
    log_info "Uvicorn processes: $uvicorn_processes"
    
    # Show disk usage
    log_info "Current directory size: $(du -sh . 2>/dev/null | cut -f1 || echo "unknown")"
}

# Function to display usage information
usage() {
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Jenkins Pipeline - Cleanup Resources Script"
    echo "Cleans up services, processes, and temporary resources"
    echo ""
    echo "Options:"
    echo "  -h, --help              Show this help message"
    echo "  --force                 Force cleanup without confirmation"
    echo "  --ports-only            Clean up only port processes"
    echo "  --files-only            Clean up only temporary files"
    echo "  --verify-only           Only verify cleanup status"
    echo "  --status                Show cleanup status"
    echo ""
    echo "Cleanup targets:"
    echo "  - FastAPI/Uvicorn services on ports: ${SERVICE_PORTS[*]}"
    echo "  - Python processes related to the project"
    echo "  - Temporary files and cache directories"
    echo "  - PID files and log files"
    echo ""
    echo "Service script: $SERVICE_SCRIPT"
    echo ""
}

# Handle command line arguments
FORCE=false
PORTS_ONLY=false
FILES_ONLY=false
VERIFY_ONLY=false
SHOW_STATUS=false

while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help)
            usage
            exit 0
            ;;
        --force)
            FORCE=true
            shift
            ;;
        --ports-only)
            PORTS_ONLY=true
            shift
            ;;
        --files-only)
            FILES_ONLY=true
            shift
            ;;
        --verify-only)
            VERIFY_ONLY=true
            shift
            ;;
        --status)
            SHOW_STATUS=true
            shift
            ;;
        *)
            log_error "Unknown option: $1"
            usage
            exit 1
            ;;
    esac
done

# Handle specific modes
if [ "$SHOW_STATUS" = true ]; then
    show_cleanup_status
    exit 0
fi

if [ "$VERIFY_ONLY" = true ]; then
    verify_cleanup
    exit 0
fi

if [ "$PORTS_ONLY" = true ]; then
    log_info "Running ports-only cleanup..."
    cleanup_remaining_processes
    verify_cleanup
    exit 0
fi

if [ "$FILES_ONLY" = true ]; then
    log_info "Running files-only cleanup..."
    cleanup_temp_files
    exit 0
fi

# Execute main function
main "$@"