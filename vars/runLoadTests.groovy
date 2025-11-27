#!/usr/bin/env groovy

/**
 * Run Load Tests - DEPRECATED SHARED LIBRARY FUNCTION
 * 
 * ⚠️ WARNING: This shared library function is DEPRECATED and no longer used.
 * 
 * The current Jenkins pipeline uses modular scripts instead:
 *   - ./scripts/jenkins/run-load-tests.sh (Jenkins wrapper script)
 *   - ./run_load_tests.sh (unified load test orchestrator)
 *   - locust-load-tests/ directory (organized test scenarios)
 * 
 * This file is kept for historical reference but the following obsolete behaviors
 * have been removed:
 *   ✗ Creating 'load-tests' directory (replaced by 'locust-load-tests')
 *   ✗ Generating simple_locustfile.py (replaced by comprehensive scenarios)
 *   ✗ Manual CSV processing (handled by modular scripts)
 * 
 * If this function is called, it will delegate to the modular script approach.
 * 
 * @deprecated Use ./scripts/jenkins/run-load-tests.sh directly in Jenkinsfile
 */
def call(Map config = [:]) {
    def loadTestDuration = config.duration ?: 30
    def maxUsers = config.maxUsers ?: 10
    def rampUpTime = config.rampUpTime ?: 10
    def targetUrl = config.targetUrl ?: 'http://localhost:8002'
    
    script {
        echo "[LOAD TEST] Starting load test with ${maxUsers} users for ${loadTestDuration}s against ${targetUrl}"
        
        try {
            // Install load testing dependencies if needed
            sh """#!/bin/bash
                set -e
                echo "[LOAD TEST] Installing/verifying load test dependencies..."
                
                if ! python -c "import locust" 2>/dev/null; then
                    echo "[LOAD TEST] Installing locust..."
                    pip install locust==2.17.0
                else
                    echo "[LOAD TEST] Locust already available"
                fi
                
                if ! python -c "import requests" 2>/dev/null; then
                    echo "[LOAD TEST] Installing requests..."
                    pip install requests==2.31.0
                else
                    echo "[LOAD TEST] Requests already available"
                fi
            """
            
            // NOTE: This shared library function is DEPRECATED and no longer used by the pipeline
            // The current pipeline uses modular scripts approach instead:
            //   - ./scripts/jenkins/run-load-tests.sh (wrapper script)
            //   - ./run_load_tests.sh (unified load test script)
            //   - locust-load-tests/ directory (organized test scenarios)
            
            echo "[DEPRECATED] runLoadTests shared library function is no longer used"
            echo "[INFO] Current pipeline uses: ./scripts/jenkins/run-load-tests.sh"
            echo "[INFO] Load tests are in: locust-load-tests/ directory"
            
            // REMOVED: Creation of obsolete 'load-tests' directory and simple locustfile.py
            // These were replaced by the unified load testing approach
            
            // Call the current modular load test script
            sh """#!/bin/bash
                set -e
                
                echo "[LOAD TEST] Executing load tests via modular script..."
                echo "[CONFIG] Using unified run_load_tests.sh with comprehensive scenario"
                
                # Use the modular Jenkins script which calls run_load_tests.sh
                if [ -f "./scripts/jenkins/run-load-tests.sh" ]; then
                    ./scripts/jenkins/run-load-tests.sh
                else
                    echo "[ERROR] Modular load test script not found"
                    echo "[ERROR] Expected: ./scripts/jenkins/run-load-tests.sh"
                    exit 1
                fi
                
                echo "[OK] Load test completed successfully"
            """
            
            echo "[OK] Load test completed via modular script"
            echo "[INFO] Results are processed by ./scripts/jenkins/run-load-tests.sh"
            
        } catch (Exception e) {
            echo "[ERROR] Load test failed: ${e.message}"
            echo "[INFO] The modular script handles error reporting and dummy results"
            echo "[WARN] Load test failed but continuing pipeline"
        }
    }
}

return this