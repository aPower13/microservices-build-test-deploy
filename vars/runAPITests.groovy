#!/usr/bin/env groovy

/**
 * Run API Tests with JUnit and Allure Reporting
 */
def call(Map config = [:]) {
    echo "[TEST] Running comprehensive API test suite"
    
    sh '''
        . "${PYTHON_ENV}/bin/activate"
        
        # Debug: Check Python environment
        echo "[DEBUG] Python Environment Debug:"
        echo "   Python path: $(which python)"
        echo "   Python version: $(python --version)"
        echo "   Pip path: $(which pip)"
        echo "   Pytest version: $(pytest --version)"
        
        # Verify services are running
        echo "[TEST] Testing API endpoints:"
        curl -f http://localhost:${USER_SERVICE_PORT}/health || echo "[WARN] User service not responding"
        curl -f http://localhost:${TASK_SERVICE_PORT}/health || echo "[WARN] Task service not responding"
        
        # Run comprehensive test suite with multiple report formats
        echo "[TEST] Executing test suite with multiple reporters..."
        
        # Enhanced pytest command with JUnit XML support
        pytest -v \\
            --tb=short \\
            --strict-markers \\
            --disable-warnings \\
            --maxfail=5 \\
            --durations=10 \\
            --cov=. \\
            --cov-report=html:test-reports/coverage \\
            --cov-report=xml:test-reports/coverage.xml \\
            --cov-report=json:test-reports/coverage.json \\
            --html=test-reports/comprehensive_api_test_report.html \\
            --self-contained-html \\
            --json-report \\
            --json-report-file=test-reports/comprehensive_report.json \\
            --junit-xml=test-reports/junit-results.xml \\
            --allure-dir=allure-results \\
            tests/ || test_exit_code=$?
        
        # Check if test results exist and handle exit codes
        if [ ! -f "test-reports/comprehensive_api_test_report.html" ]; then
            echo "[WARN] HTML report not generated, creating fallback..."
            echo "<html><body><h1>Test execution failed - no HTML report generated</h1></body></html>" > test-reports/comprehensive_api_test_report.html
        fi
        
        # Ensure JUnit XML exists for Jenkins processing
        if [ ! -f "test-reports/junit-results.xml" ]; then
            echo "[WARN] JUnit XML not generated, creating empty report..."
            cat > test-reports/junit-results.xml << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<testsuites name="pytest" tests="0" failures="0" errors="0" time="0.0" timestamp="$(date -u +%Y-%m-%dT%H:%M:%S)" hostname="$(hostname)">
    <testsuite name="fallback" tests="0" failures="0" errors="0" time="0.0" timestamp="$(date -u +%Y-%m-%dT%H:%M:%S)" hostname="$(hostname)">
    </testsuite>
</testsuites>
EOF
        fi
        
        # Validate JUnit XML structure
        if [ -f "test-reports/junit-results.xml" ]; then
            echo "[DEBUG] JUnit XML validation:"
            head -5 test-reports/junit-results.xml
            echo "   File size: $(wc -c < test-reports/junit-results.xml) bytes"
            echo "   Test suites: $(grep -c '<testsuite' test-reports/junit-results.xml || echo '0')"
            echo "   Test cases: $(grep -c '<testcase' test-reports/junit-results.xml || echo '0')"
        fi
        
        # Generate Allure results count
        if [ -d "allure-results" ]; then
            allure_files=$(find allure-results -name "*.json" -o -name "*.txt" -o -name "*.properties" | wc -l)
            echo "[OK] Allure results found: $allure_files files"
            
            # Generate Allure HTML report if CLI is available
            if command -v allure >/dev/null 2>&1; then
                export PATH="${ALLURE_HOME}/bin:$PATH"
                echo "[INFO] Generating Allure HTML report..."
                allure generate allure-results --clean -o allure-report
                echo "[OK] Allure HTML report generated successfully"
            fi
        fi
        
        # Exit with original test exit code if tests failed
        [ ${test_exit_code:-0} -eq 0 ] && echo "[OK] Tests completed successfully"
        exit ${test_exit_code:-0}
    '''
    
    // Enhanced test reporting
    echo "[INFO] Generating Enhanced Test Reports..."
    sh '''
        # Generate enhanced analytics (only if comprehensive report exists)
        if [ -f "${WORKSPACE}/test-reports/comprehensive_report.json" ]; then
            . "${PYTHON_ENV}/bin/activate"
            python3 enhance_test_reports.py
        else
            echo "[WARN] No comprehensive test report found"
        fi
        
        # Generate build summary for Jenkins
        . "${PYTHON_ENV}/bin/activate"
        python3 << 'PYTHON_EOF'
import json
import os
from pathlib import Path

# Read test results for build description
jenkins_summary_file = Path("test-reports/jenkins_summary.json")
if jenkins_summary_file.exists():
    with open(jenkins_summary_file) as f:
        data = json.load(f)
    
    total = data.get("total_tests", 0)
    passed = data.get("passed_tests", 0)
    pass_rate = data.get("pass_rate", 0)
    duration = data.get("duration", 0)
    
    print("[RESULTS] Test Execution Results:")
    print("   Total Tests: {}".format(total))
    print("   [PASS] Passed: {}".format(passed))
    print("   [RATE] Pass Rate: {:.1f}%".format(pass_rate))
    print("   [TIME] Duration: {:.2f}s".format(duration))
    
    print("")
    print("[SAVE] Enhanced test summary saved to: jenkins_summary.json")
else:
    print("[WARN] No Jenkins summary file found")
PYTHON_EOF
        
        echo ""
        echo "[OK] API Tests stage completed successfully"
        echo "   Test results and reports have been generated and will be published"
    '''
}

return this