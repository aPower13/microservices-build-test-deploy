#!/bin/bash
#
# Jenkins Pipeline - Run Load Tests Script
# Executes unified comprehensive load test using run_load_tests.sh
#
# This script automatically configures load tests for CI/CD pipeline execution:
# - Uses the unified run_load_tests.sh script with comprehensive test scenario only
# - Sets NON_INTERACTIVE=true to prevent prompts
# - Runs only the comprehensive load test scenario (25 users, 5m)
# - Organizes and collects test results for Jenkins reporting
# - Cleans up old test reports to prevent accumulation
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
SERVICE_PORTS=(8001 8002)
SERVICE_NAMES=("Task Service" "User Service")
LOAD_TEST_SCRIPT=""  # Will be detected in validate_environment
TEST_REPORTS_DIR="test-reports"
HEALTH_CHECK_TIMEOUT=5
SERVICE_RESTART_WAIT=10

# Jenkins non-interactive environment variables
export NON_INTERACTIVE=true

# Load test scenarios (using unified run_load_tests.sh script)
LOAD_TEST_SCENARIOS=(
    "comprehensive"    # Comprehensive load test (25 users, 5m) - Jenkins CI/CD focused
)

# Main function
main() {
    log_info "Running unified load tests using run_load_tests.sh..."
    
    # Activate virtual environment
    activate_venv
    
    # Validate environment
    validate_environment
    
    # Verify services are ready
    verify_services_ready
    
    # Run load tests
    if is_services_ready; then
        execute_load_tests
    else
        create_dummy_results
    fi
    
    log_success "Load tests stage completed"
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

# Function to validate environment
validate_environment() {
    log_info "Validating load test environment..."
    
    # Show environment info
    log_info "Current directory: $(pwd)"
    log_info "Python version: $(python --version 2>&1)"
    log_info "Virtual environment: ${VIRTUAL_ENV:-'None'}"
    
    # Check if unified load test script exists
    LOAD_TEST_SCRIPT_PATHS=(
        "./run_load_tests.sh"
        "./locust-load-tests/../run_load_tests.sh"
        "../run_load_tests.sh"
    )
    
    LOAD_TEST_SCRIPT=""
    for path in "${LOAD_TEST_SCRIPT_PATHS[@]}"; do
        if [ -f "$path" ]; then
            LOAD_TEST_SCRIPT="$path"
            chmod +x "$LOAD_TEST_SCRIPT"
            log_success "Unified load test script found: $LOAD_TEST_SCRIPT"
            break
        fi
    done
    
    if [ -z "$LOAD_TEST_SCRIPT" ]; then
        log_error "Unified load test script not found at any of these paths: ${LOAD_TEST_SCRIPT_PATHS[*]}"
        log_info "Current directory: $(pwd)"
        log_info "Available files in root:"
        ls -la *.sh 2>/dev/null || echo "No .sh files found in root"
        log_info "Available files in parent:"
        ls -la ../*.sh 2>/dev/null || echo "No .sh files found in parent"
        
        log_error "Cannot proceed without unified load test script"
        exit 1
    fi
    
    # Clean up old/deprecated load test reports only (don't touch API test reports)
    if [ -d "$TEST_REPORTS_DIR" ]; then
        log_info "Cleaning up old load test reports..."
        # Only remove deprecated load test report names
        rm -f "$TEST_REPORTS_DIR/comprehensive_test_report.html" 2>/dev/null || true
        rm -f "$TEST_REPORTS_DIR/comprehensive_test_report_robust.html" 2>/dev/null || true
        rm -f "$TEST_REPORTS_DIR/comprehensive_test_report_download.html" 2>/dev/null || true
        rm -f "$TEST_REPORTS_DIR/comprehensive_test_report_original.html" 2>/dev/null || true
        rm -f "$TEST_REPORTS_DIR/locust_static_report.html" 2>/dev/null || true
        rm -f "$TEST_REPORTS_DIR/comprehensive_test_results_stats.csv" 2>/dev/null || true
        log_success "Old load test reports cleaned up"
    fi
    
    # Create reports directory
    mkdir -p "$TEST_REPORTS_DIR"
    log_success "Test reports directory: $TEST_REPORTS_DIR"
}

# Function to verify services are ready
verify_services_ready() {
    log_info "Verifying services are running before load test..."
    
    # Check for running uvicorn processes
    local uvicorn_processes
    uvicorn_processes=$(ps aux | grep uvicorn | grep -v grep | wc -l)
    
    if [ "$uvicorn_processes" -gt 0 ]; then
        log_success "Found $uvicorn_processes uvicorn processes running"
    else
        log_warn "No uvicorn processes found"
    fi
    
    # Check each service port
    local services_ready=true
    
    for i in "${!SERVICE_PORTS[@]}"; do
        local port="${SERVICE_PORTS[$i]}"
        local service_name="${SERVICE_NAMES[$i]}"
        
        if check_service_health "$port"; then
            log_success "$service_name on port $port is responding"
        else
            log_error "$service_name on port $port is not responding"
            services_ready=false
        fi
    done
    
    # Attempt service restart if not ready
    if [ "$services_ready" = false ]; then
        attempt_service_restart
    fi
}

# Function to check individual service health
check_service_health() {
    local port=$1
    local health_url="http://localhost:$port/docs"
    
    if curl -f -s --connect-timeout "$HEALTH_CHECK_TIMEOUT" "$health_url" >/dev/null 2>&1; then
        return 0
    else
        return 1
    fi
}

# Function to attempt service restart
attempt_service_restart() {
    log_error "Services are not ready for load testing"
    log_info "Attempting to restart services..."
    
    if [ -f "./scripts/manage_services.sh" ]; then
        chmod +x ./scripts/manage_services.sh
        
        if ./scripts/manage_services.sh restart; then
            log_info "Service restart initiated, waiting $SERVICE_RESTART_WAIT seconds..."
            sleep "$SERVICE_RESTART_WAIT"
            
            # Re-check services after restart
            log_info "Verifying services after restart..."
            for i in "${!SERVICE_PORTS[@]}"; do
                local port="${SERVICE_PORTS[$i]}"
                local service_name="${SERVICE_NAMES[$i]}"
                
                if check_service_health "$port"; then
                    log_success "$service_name is now responding"
                else
                    log_warn "$service_name is still not responding"
                fi
            done
        else
            log_error "Service restart failed"
        fi
    else
        log_error "Service management script not found at ./scripts/manage_services.sh"
    fi
}

# Function to check if services are ready
is_services_ready() {
    for port in "${SERVICE_PORTS[@]}"; do
        if ! check_service_health "$port"; then
            return 1
        fi
    done
    return 0
}

# Function to execute load tests
execute_load_tests() {
    log_success "Services ready - executing unified load tests..."
    
    # Run unified load tests using multiple scenarios
    run_unified_load_tests
    
    # Organize and collect test results
    organize_test_results
    
    log_success "All load tests completed"
}

# Function to run unified load tests
run_unified_load_tests() {
    if [ -z "$LOAD_TEST_SCRIPT" ]; then
        log_error "Unified load test script not available"
        return 1
    fi
    
    log_info "Running unified load tests with multiple scenarios..."
    
    # Set environment for non-interactive mode
    export NON_INTERACTIVE=true
    export LOG_LEVEL=${LOG_LEVEL:-INFO}
    
    # Run each configured load test scenario
    for scenario in "${LOAD_TEST_SCENARIOS[@]}"; do
        log_info "Running load test scenario: $scenario"
        
        if "$LOAD_TEST_SCRIPT" "$scenario"; then
            log_success "Load test scenario '$scenario' completed successfully"
        else
            log_warn "Load test scenario '$scenario' failed or had issues, continuing..."
        fi
        
        # Brief pause between scenarios
        sleep 5
    done
}

# Function to collect and organize test results
organize_test_results() {
    log_info "Organizing unified load test results..."
    
    local reports_found=false
    
    # Look for Locust HTML reports in the load_test_results directory
    if [ -d "load_test_results" ]; then
        log_info "Checking load_test_results directory for reports..."
        
        # Find and copy the comprehensive test report
        local original_comprehensive=$(find load_test_results -name "comprehensive_test_report.html" -type f | head -1)
        if [ -n "$original_comprehensive" ] && [ -f "$original_comprehensive" ]; then
            local original_size=$(wc -c < "$original_comprehensive" 2>/dev/null || echo "0")
            log_info "Found original comprehensive test report: $original_comprehensive (${original_size} bytes)"
            
            # Copy and rename to better name
            cp "$original_comprehensive" "$TEST_REPORTS_DIR/comprehensive_load_test_report.html"
            log_success "Comprehensive load test report copied: comprehensive_load_test_report.html"
            reports_found=true
        fi
        
        # Find and copy CSV stats files
        find load_test_results -name "*stats.csv" -type f -exec cp {} "$TEST_REPORTS_DIR/" \; 2>/dev/null || true
        
        # Copy CSV results files (without _stats suffix)
        find load_test_results -name "*_results.csv" -type f -exec cp {} "$TEST_REPORTS_DIR/" \; 2>/dev/null || true
        
        if [ "$reports_found" = true ]; then
            log_success "Load test reports found and copied from load_test_results/"
        fi
    fi
    
    # Also check locust-load-tests directory (secondary location)
    if [ -d "locust-load-tests" ]; then
        log_info "Checking locust-load-tests directory for additional reports..."
        
        # Copy any CSV stats files
        find locust-load-tests -name "*stats*.csv" -type f -exec cp {} "$TEST_REPORTS_DIR/" \; 2>/dev/null || true
    fi
    
    if [ "$reports_found" = true ]; then
        log_success "Load test reports successfully copied to $TEST_REPORTS_DIR/"
    else
        log_warn "No load test HTML reports found"
    fi
}

# Function to create dummy results for pipeline continuity
create_dummy_results() {
    log_warn "Load test skipped - services not available"
    log_info "Creating dummy load test results for pipeline continuity..."
    
    # Create minimal HTML report
    cat > "$TEST_REPORTS_DIR/load_test_report.html" << 'EOF'
<!DOCTYPE html>
<html>
<head>
    <title>Load Test - Services Unavailable</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 40px; }
        .warning { background: #fff3cd; border: 1px solid #ffeaa7; padding: 15px; border-radius: 4px; }
        .info { background: #d1ecf1; border: 1px solid #bee5eb; padding: 15px; border-radius: 4px; margin-top: 15px; }
    </style>
</head>
<body>
    <h1>Load Test Skipped</h1>
    <div class="warning">
        <h3>⚠️ Services Not Available</h3>
        <p>Load test was skipped because the required services were not available or not responding.</p>
    </div>
    <div class="info">
        <h3>ℹ️ Pipeline Continuity</h3>
        <p>This is a pipeline continuity measure to prevent total build failure.</p>
        <p>Please check service startup logs and connectivity before re-running load tests.</p>
    </div>
    <h3>Expected Services:</h3>
    <ul>
        <li>Task Service (port 8001)</li>
        <li>User Service (port 8002)</li>
    </ul>
    <h3>Troubleshooting:</h3>
    <ol>
        <li>Check if services started successfully in previous pipeline stages</li>
        <li>Verify service health endpoints are responding</li>
        <li>Check for port conflicts or resource constraints</li>
        <li>Review service startup logs</li>
    </ol>
</body>
</html>
EOF
    
    # Create minimal CSV for compatibility with performance plugins
    cat > "$TEST_REPORTS_DIR/load_test_results_stats.csv" << 'EOF'
Type,Name,Request Count,Failure Count,Median Response Time,Average Response Time,Min Response Time,Max Response Time,Average Content Size,Requests/s,Failures/s,50%,66%,75%,80%,90%,95%,98%,99%,99.9%,99.99%,100%
GET,/skipped,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
EOF
    
    # Create JUnit XML for Jenkins test results
    cat > "$TEST_REPORTS_DIR/load-tests-junit.xml" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<testsuites name="load-tests" tests="1" failures="0" errors="1" time="0">
    <testsuite name="LoadTests" tests="1" failures="0" errors="1" time="0">
        <testcase classname="LoadTests" name="test_services_availability" time="0">
            <error type="ServicesUnavailable" message="Required services were not available for load testing"/>
        </testcase>
    </testsuite>
</testsuites>
EOF
    
    log_success "Dummy load test results created for pipeline continuity"
}

# Function to display usage information
usage() {
    echo "Usage: $0 [OPTIONS] [USERS] [SPAWN_RATE] [DURATION]"
    echo ""
    echo "Jenkins Pipeline - Run Load Tests Script"
    echo "Executes unified load tests using run_load_tests.sh with multiple scenarios"
    echo ""
    echo "Options:"
    echo "  -h, --help              Show this help message"
    echo "  --scenario-only SCENARIO Run only specified scenario"
    echo "  --skip-service-check    Skip service availability check"
    echo "  --reports-dir DIR       Set test reports directory (default: $TEST_REPORTS_DIR)"
    echo ""
    echo "Expected Services:"
    for i in "${!SERVICE_PORTS[@]}"; do
        echo "  - ${SERVICE_NAMES[$i]} (port ${SERVICE_PORTS[$i]})"
    done
    echo ""
    echo "Load Test Scenarios:"
    for scenario in "${LOAD_TEST_SCENARIOS[@]}"; do
        echo "  - $scenario"
    done
    echo ""
}

# Handle command line arguments
SCENARIO_ONLY=""
SKIP_SERVICE_CHECK=false

while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help)
            usage
            exit 0
            ;;
        --scenario-only)
            SCENARIO_ONLY="$2"
            shift 2
            ;;
        --skip-service-check)
            SKIP_SERVICE_CHECK=true
            shift
            ;;
        --reports-dir)
            TEST_REPORTS_DIR="$2"
            shift 2
            ;;
        --*)
            log_error "Unknown option: $1"
            usage
            exit 1
            ;;
        *)
            # No additional parameters needed for unified approach
            break
            ;;
    esac
done

# Override for scenario-only mode
if [ -n "$SCENARIO_ONLY" ]; then
    LOAD_TEST_SCENARIOS=("$SCENARIO_ONLY")
    log_info "Running only scenario: $SCENARIO_ONLY"
fi

# Override service check if requested
if [ "$SKIP_SERVICE_CHECK" = true ]; then
    verify_services_ready() {
        log_warn "Skipping service availability check as requested"
    }
    is_services_ready() {
        return 0
    }
fi

# Execute main function
main "$@"