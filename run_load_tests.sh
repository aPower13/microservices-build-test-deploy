#!/bin/bash

# FastAPI Microservices Load Testing Script
# Usage: ./run_load_tests.sh [option]

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
USER_SERVICE_URL="http://localhost:8002"
TASK_SERVICE_URL="http://localhost:8001"
RESULTS_DIR="load_test_results"
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
NON_INTERACTIVE=false

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to check if services are running
check_services() {
    print_status "Checking if services are running..."
    
    # Check User Service
    if curl -s "$USER_SERVICE_URL" > /dev/null 2>&1; then
        print_success "User Service (port 8002) is running"
    else
        print_error "User Service (port 8002) is not running!"
        print_status "Please start services with: ./start_services.sh start"
        exit 1
    fi
    
    # Check Task Service
    if curl -s "$TASK_SERVICE_URL" > /dev/null 2>&1; then
        print_success "Task Service (port 8001) is running"
    else
        print_error "Task Service (port 8001) is not running!"
        print_status "Please start services with: ./start_services.sh start"
        exit 1
    fi
}

# Function to run quick load test
run_quick_test() {
    print_status "Running quick load test..."
    
    local output_dir="$RESULTS_DIR/quick_test_$TIMESTAMP"
    mkdir -p "$output_dir"
    
    cd locust-load-tests
    
    locust -f scenarios/baseline_test.py \
        --users 10 \
        --spawn-rate 2 \
        --run-time 60s \
        --headless \
        --html "../$output_dir/quick_test_report.html" \
        --csv "../$output_dir/quick_test_results"
    
    cd ..
    print_success "Quick test completed. Results saved to $output_dir/"
}

# Function to run comprehensive load test
run_comprehensive_test() {
    print_status "Running comprehensive load test..."
    
    local output_dir="$RESULTS_DIR/comprehensive_test_$TIMESTAMP"
    mkdir -p "$output_dir"
    
    cd locust-load-tests
    
    locust -f scenarios/comprehensive_test.py \
        --users 25 \
        --spawn-rate 5 \
        --run-time 300s \
        --headless \
        --html "../$output_dir/comprehensive_test_report.html" \
        --csv "../$output_dir/comprehensive_load_test_results"
    
    cd ..
    print_success "Comprehensive test completed. Results saved to $output_dir/"
}

# Function to run spike test
run_spike_test() {
    print_status "Running spike load test..."
    
    local output_dir="$RESULTS_DIR/spike_test_$TIMESTAMP"
    mkdir -p "$output_dir"
    
    cd locust-load-tests
    
    locust -f scenarios/spike_test.py \
        --users 50 \
        --spawn-rate 10 \
        --run-time 180s \
        --headless \
        --html "../$output_dir/spike_test_report.html" \
        --csv "../$output_dir/spike_test_results"
    
    cd ..
    print_success "Spike test completed. Results saved to $output_dir/"
}

# Function to run throughput test
run_throughput_test() {
    print_status "Running throughput load test..."
    
    local output_dir="$RESULTS_DIR/throughput_test_$TIMESTAMP"
    mkdir -p "$output_dir"
    
    cd locust-load-tests
    
    locust -f scenarios/throughput_test.py \
        --users 100 \
        --spawn-rate 5 \
        --run-time 600s \
        --headless \
        --html "../$output_dir/throughput_test_report.html" \
        --csv "../$output_dir/throughput_test_results"
    
    cd ..
    print_success "Throughput test completed. Results saved to $output_dir/"
}

# Function to run legacy test
run_legacy_test() {
    print_status "Running legacy microservice test..."
    
    local output_dir="$RESULTS_DIR/legacy_test_$TIMESTAMP"
    mkdir -p "$output_dir"
    
    cd locust-load-tests
    
    locust -f scenarios/legacy_microservice_test.py \
        --users 15 \
        --spawn-rate 3 \
        --run-time 120s \
        --headless \
        --html "../$output_dir/legacy_test_report.html" \
        --csv "../$output_dir/legacy_test_results"
    
    cd ..
    print_success "Legacy test completed. Results saved to $output_dir/"
}

# Function to run multihost test
run_multihost_test() {
    print_status "Running multi-host microservices test..."
    
    local output_dir="$RESULTS_DIR/multihost_test_$TIMESTAMP"
    mkdir -p "$output_dir"
    
    cd locust-load-tests
    
    locust -f scenarios/multihost_test.py \
        --users 20 \
        --spawn-rate 4 \
        --run-time 240s \
        --headless \
        --html "../$output_dir/multihost_test_report.html" \
        --csv "../$output_dir/multihost_test_results"
    
    cd ..
    print_success "Multi-host test completed. Results saved to $output_dir/"
}

# Function to run custom test with parameters
run_custom_test() {
    local scenario=${1:-"baseline_test.py"}
    local users=${2:-10}
    local spawn_rate=${3:-2}
    local run_time=${4:-60s}
    
    print_status "Running custom test with scenario: $scenario, users: $users, spawn-rate: $spawn_rate, run-time: $run_time"
    
    local output_dir="$RESULTS_DIR/custom_test_$TIMESTAMP"
    mkdir -p "$output_dir"
    
    cd locust-load-tests
    
    locust -f "scenarios/$scenario" \
        --users "$users" \
        --spawn-rate "$spawn_rate" \
        --run-time "$run_time" \
        --headless \
        --html "../$output_dir/custom_test_report.html" \
        --csv "../$output_dir/custom_test_results"
    
    cd ..
    print_success "Custom test completed. Results saved to $output_dir/"
}

# Function to show usage
show_usage() {
    echo "FastAPI Microservices Load Testing Script"
    echo "Usage: $0 [option]"
    echo ""
    echo "Options:"
    echo "  quick        - Run quick baseline test (10 users, 60s)"
    echo "  comprehensive- Run comprehensive test (25 users, 5m)"
    echo "  spike        - Run spike test (50 users, 3m)"
    echo "  throughput   - Run throughput test (100 users, 10m)"
    echo "  legacy       - Run legacy microservice test (15 users, 2m)"
    echo "  multihost    - Run multi-host test (20 users, 4m)"
    echo "  custom       - Run custom test (prompts for parameters)"
    echo "  help         - Show this help message"
    echo ""
    echo "Environment Variables:"
    echo "  NON_INTERACTIVE=true - Run in CI/CD mode"
    echo "  USER_SERVICE_URL     - User service URL (default: http://localhost:8002)"
    echo "  TASK_SERVICE_URL     - Task service URL (default: http://localhost:8001)"
    echo ""
    echo "Examples:"
    echo "  ./run_load_tests.sh quick"
    echo "  ./run_load_tests.sh spike"
    echo "  ./run_load_tests.sh throughput"
    echo "  ./run_load_tests.sh legacy"
    echo "  ./run_load_tests.sh multihost"
    echo "  NON_INTERACTIVE=true ./run_load_tests.sh comprehensive"
}

# Function to get test summary
get_test_summary() {
    print_status "Recent test results:"
    
    if [ -d "$RESULTS_DIR" ]; then
        # Get the latest test directory
        local latest_dir=$(ls -1t "$RESULTS_DIR" | head -1)
        if [ -n "$latest_dir" ]; then
            print_success "Latest test: $latest_dir"
            
            # Look for CSV results file
            local results_file="$RESULTS_DIR/$latest_dir"
            if [ -f "$results_file"/*_stats.csv ]; then
                print_status "Results summary available in: $results_file/"
            fi
        else
            print_warning "No test results found"
        fi
    else
        print_warning "No test results directory found"
    fi
}

# Main script logic
main() {
    echo "🚀 FastAPI Microservices Load Testing"
    echo "====================================="
    
    # Parse command line arguments
    case "${1:-help}" in
        "quick")
            check_services
            run_quick_test
            get_test_summary
            ;;
        "comprehensive")
            check_services
            run_comprehensive_test
            get_test_summary
            ;;
        "spike")
            check_services
            run_spike_test
            get_test_summary
            ;;
        "throughput")
            check_services
            run_throughput_test
            get_test_summary
            ;;
        "legacy")
            check_services
            run_legacy_test
            get_test_summary
            ;;
        "multihost")
            check_services
            run_multihost_test
            get_test_summary
            ;;
        "custom")
            check_services
            if [ "$NON_INTERACTIVE" != "true" ]; then
                echo "Enter test parameters:"
                read -p "Scenario file (default: baseline_test.py): " scenario
                read -p "Number of users (default: 10): " users
                read -p "Spawn rate (default: 2): " spawn_rate
                read -p "Run time (default: 60s): " run_time
                
                scenario=${scenario:-baseline_test.py}
                users=${users:-10}
                spawn_rate=${spawn_rate:-2}
                run_time=${run_time:-60s}
            else
                scenario="baseline_test.py"
                users=10
                spawn_rate=2
                run_time="60s"
            fi
            
            run_custom_test "$scenario" "$users" "$spawn_rate" "$run_time"
            get_test_summary
            ;;
        "summary")
            get_test_summary
            ;;
        "help"|*)
            show_usage
            ;;
    esac
}

# Run main function with all arguments
main "$@"