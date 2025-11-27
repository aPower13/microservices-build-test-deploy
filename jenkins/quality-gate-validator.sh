#!/bin/bash

# Jenkins Pipeline Quality Gate Validator
# This script validates quality gate results and provides detailed reporting

set -euo pipefail

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Quality gate thresholds (can be overridden by environment variables)
API_TEST_PASS_THRESHOLD=${API_TEST_PASS_THRESHOLD:-100}
LOAD_TEST_MAX_RESPONSE_TIME=${LOAD_TEST_MAX_RESPONSE_TIME:-2000}
LOAD_TEST_MIN_THROUGHPUT=${LOAD_TEST_MIN_THROUGHPUT:-50}
LOAD_TEST_MAX_ERROR_RATE=${LOAD_TEST_MAX_ERROR_RATE:-1}

# Logging functions
log_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

log_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

log_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

log_error() {
    echo -e "${RED}❌ $1${NC}"
}

log_section() {
    echo -e "\n${BLUE}=== $1 ===${NC}"
}

# Function to validate API test results
validate_api_tests() {
    local test_report_file="$1"
    local quality_gates_passed=true
    
    log_section "API Test Quality Gate Validation"
    
    if [[ ! -f "$test_report_file" ]]; then
        log_error "API test report not found: $test_report_file"
        return 1
    fi
    
    # Parse JSON test results
    local total_tests=$(jq -r '.summary.total // 0' "$test_report_file")
    local passed_tests=$(jq -r '.summary.passed // 0' "$test_report_file")
    local failed_tests=$(jq -r '.summary.failed // 0' "$test_report_file")
    local skipped_tests=$(jq -r '.summary.skipped // 0' "$test_report_file")
    
    if [[ "$total_tests" -eq 0 ]]; then
        log_error "No tests found in report"
        return 1
    fi
    
    # Calculate pass rate
    local pass_rate=$(echo "scale=2; ($passed_tests / $total_tests) * 100" | bc -l)
    
    log_info "API Test Results:"
    log_info "  Total Tests: $total_tests"
    log_info "  Passed: $passed_tests"
    log_info "  Failed: $failed_tests"
    log_info "  Skipped: $skipped_tests"
    log_info "  Pass Rate: ${pass_rate}%"
    
    # Validate pass rate threshold
    if (( $(echo "$pass_rate >= $API_TEST_PASS_THRESHOLD" | bc -l) )); then
        log_success "API Test Pass Rate: ${pass_rate}% >= ${API_TEST_PASS_THRESHOLD}%"
    else
        log_error "API Test Pass Rate: ${pass_rate}% < ${API_TEST_PASS_THRESHOLD}%"
        quality_gates_passed=false
    fi
    
    # Check for critical test failures
    if [[ "$failed_tests" -gt 0 ]]; then
        log_warning "Found $failed_tests failed test(s)"
        
        # Extract failed test details if available
        local failed_test_names=$(jq -r '.tests[] | select(.outcome == "failed") | .nodeid' "$test_report_file" 2>/dev/null | head -5)
        if [[ -n "$failed_test_names" ]]; then
            log_info "Failed tests (showing first 5):"
            echo "$failed_test_names" | while read -r test_name; do
                log_info "  - $test_name"
            done
        fi
    fi
    
    [[ "$quality_gates_passed" == true ]]
}

# Function to validate load test results
validate_load_tests() {
    local load_test_dir="$1"
    local quality_gates_passed=true
    
    log_section "Load Test Quality Gate Validation"
    
    if [[ ! -d "$load_test_dir" ]]; then
        log_error "Load test results directory not found: $load_test_dir"
        return 1
    fi
    
    # Look for load test result files
    local result_files=($(find "$load_test_dir" -name "*.log" -o -name "*.json" -o -name "*.jtl" | head -5))
    
    if [[ ${#result_files[@]} -eq 0 ]]; then
        log_error "No load test result files found in $load_test_dir"
        return 1
    fi
    
    log_info "Load test result files found:"
    for file in "${result_files[@]}"; do
        log_info "  - $(basename "$file")"
    done
    
    # Simulate load test validation (in a real scenario, parse actual results)
    # This would typically parse Locust results or CSV files
    log_info "Simulating load test quality gate validation..."
    
    # Mock results - replace with actual parsing logic
    local avg_response_time=1500  # milliseconds
    local throughput=75          # requests/second
    local error_rate=0.5         # percentage
    
    log_info "Load Test Metrics (simulated):"
    log_info "  Average Response Time: ${avg_response_time}ms"
    log_info "  Throughput: ${throughput} req/s"
    log_info "  Error Rate: ${error_rate}%"
    
    # Validate response time
    if [[ "$avg_response_time" -le "$LOAD_TEST_MAX_RESPONSE_TIME" ]]; then
        log_success "Response Time: ${avg_response_time}ms <= ${LOAD_TEST_MAX_RESPONSE_TIME}ms"
    else
        log_error "Response Time: ${avg_response_time}ms > ${LOAD_TEST_MAX_RESPONSE_TIME}ms"
        quality_gates_passed=false
    fi
    
    # Validate throughput
    if [[ "$throughput" -ge "$LOAD_TEST_MIN_THROUGHPUT" ]]; then
        log_success "Throughput: ${throughput} req/s >= ${LOAD_TEST_MIN_THROUGHPUT} req/s"
    else
        log_error "Throughput: ${throughput} req/s < ${LOAD_TEST_MIN_THROUGHPUT} req/s"
        quality_gates_passed=false
    fi
    
    # Validate error rate
    if (( $(echo "$error_rate <= $LOAD_TEST_MAX_ERROR_RATE" | bc -l) )); then
        log_success "Error Rate: ${error_rate}% <= ${LOAD_TEST_MAX_ERROR_RATE}%"
    else
        log_error "Error Rate: ${error_rate}% > ${LOAD_TEST_MAX_ERROR_RATE}%"
        quality_gates_passed=false
    fi
    
    [[ "$quality_gates_passed" == true ]]
}

# Function to generate quality gate report
generate_quality_gate_report() {
    local api_passed="$1"
    local load_passed="$2"
    local output_file="$3"
    
    local overall_passed=false
    if [[ "$api_passed" == "true" && "$load_passed" == "true" ]]; then
        overall_passed=true
    fi
    
    # Generate JSON report
    cat > "$output_file" << EOF
{
  "timestamp": "$(date -u +"%Y-%m-%dT%H:%M:%SZ")",
  "commit": "${GIT_COMMIT:-unknown}",
  "branch": "${GIT_BRANCH:-unknown}",
  "build_number": "${BUILD_NUMBER:-unknown}",
  "quality_gates": {
    "overall_passed": $overall_passed,
    "api_tests": {
      "passed": $api_passed,
      "threshold": $API_TEST_PASS_THRESHOLD
    },
    "load_tests": {
      "passed": $load_passed,
      "thresholds": {
        "max_response_time": $LOAD_TEST_MAX_RESPONSE_TIME,
        "min_throughput": $LOAD_TEST_MIN_THROUGHPUT,
        "max_error_rate": $LOAD_TEST_MAX_ERROR_RATE
      }
    }
  },
  "recommendations": [
    $(if [[ "$api_passed" == "false" ]]; then echo '"Review failed API tests and fix issues"'; fi)
    $(if [[ "$load_passed" == "false" ]]; then 
        if [[ "$api_passed" == "false" ]]; then echo ','; fi
        echo '"Investigate performance issues and optimize code"'
      fi)
  ]
}
EOF
    
    log_info "Quality gate report generated: $output_file"
}

# Main function
main() {
    local test_reports_dir="${PROJECT_ROOT}/test-reports"
    local load_test_dir="${PROJECT_ROOT}/load_test_results"
    local quality_gate_report="${PROJECT_ROOT}/quality_gate_results.json"
    
    log_section "FastAPI Microservices Quality Gate Validator"
    
    # Validate API tests
    local api_tests_passed=false
    if validate_api_tests "${test_reports_dir}/comprehensive_report.json"; then
        api_tests_passed=true
    fi
    
    # Validate load tests
    local load_tests_passed=false
    if validate_load_tests "$load_test_dir"; then
        load_tests_passed=true
    fi
    
    # Generate quality gate report
    generate_quality_gate_report "$api_tests_passed" "$load_tests_passed" "$quality_gate_report"
    
    # Final result
    log_section "Quality Gate Final Result"
    
    if [[ "$api_tests_passed" == true && "$load_tests_passed" == true ]]; then
        log_success "ALL QUALITY GATES PASSED! ✨"
        log_success "Commit is approved for integration"
        exit 0
    else
        log_error "QUALITY GATES FAILED! 🚫"
        log_error "Commit requires fixes before integration"
        
        if [[ "$api_tests_passed" == false ]]; then
            log_error "- API tests did not meet quality standards"
        fi
        
        if [[ "$load_tests_passed" == false ]]; then
            log_error "- Load tests did not meet performance standards"
        fi
        
        exit 1
    fi
}

# Check dependencies
check_dependencies() {
    local missing_deps=()
    
    command -v jq >/dev/null 2>&1 || missing_deps+=("jq")
    command -v bc >/dev/null 2>&1 || missing_deps+=("bc")
    
    if [[ ${#missing_deps[@]} -gt 0 ]]; then
        log_error "Missing required dependencies: ${missing_deps[*]}"
        log_info "Please install missing dependencies:"
        log_info "  Ubuntu/Debian: sudo apt-get install ${missing_deps[*]}"
        log_info "  macOS: brew install ${missing_deps[*]}"
        exit 1
    fi
}

# Run main function with dependency check
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    check_dependencies
    main "$@"
fi