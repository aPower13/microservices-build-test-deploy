#!/usr/bin/env groovy

/**
 * FastAPI Microservices Build Pipeline
 * Shared Library for simplified Jenkins pipeline execution
 */

def call(Map config = [:]) {
    // Default configuration
    def defaultConfig = [
        pythonVersion: '3.9',
        testTimeout: 15,
        loadTestUsers: 5,
        loadTestDuration: 30,
        apiTestPassThreshold: 100,
        loadTestMaxResponseTime: 2000,
        loadTestMinThroughput: 50,
        loadTestMaxErrorRate: 1.0,
        enableAllureReports: true,
        enableJUnitReports: true,
        enableCoverage: true
    ]
    
    // Merge user config with defaults
    def finalConfig = defaultConfig + config
    
    pipeline {
        agent any
        
        options {
            buildDiscarder(logRotator(numToKeepStr: '10'))
            timeout(time: 30, unit: 'MINUTES')
            skipDefaultCheckout(true)
            ansiColor('xterm')
        }
        
        environment {
            PYTHON_ENV = "${WORKSPACE}/.venv"
            ALLURE_HOME = "${WORKSPACE}/tools/allure"
            ALLURE_VERSION = "2.24.0"
            
            // Test thresholds
            API_TEST_PASS_THRESHOLD = "${finalConfig.apiTestPassThreshold}"
            LOAD_TEST_MAX_RESPONSE_TIME = "${finalConfig.loadTestMaxResponseTime}"
            LOAD_TEST_MIN_THROUGHPUT = "${finalConfig.loadTestMinThroughput}" 
            LOAD_TEST_MAX_ERROR_RATE = "${finalConfig.loadTestMaxErrorRate}"
            
            // Service ports
            USER_SERVICE_PORT = "8002"
            TASK_SERVICE_PORT = "8001"
        }
        
        triggers {
            githubPush()
        }
        
        stages {
            stage('Checkout & Setup') {
                steps {
                    setupEnvironment(finalConfig)
                }
            }
            
            stage('Environment Setup') {
                steps {
                    setupPythonEnvironment(finalConfig)
                    setupAllureCLI(finalConfig)
                }
            }
            
            stage('Start Services') {
                steps {
                    startMicroservices(finalConfig)
                }
            }
            
            stage('API Tests') {
                steps {
                    runAPITests(finalConfig)
                }
                post {
                    always {
                        publishTestReports(finalConfig)
                    }
                }
            }
            
            stage('Load Testing') {
                steps {
                    runLoadTests(finalConfig)
                }
                post {
                    always {
                        publishLoadTestReports(finalConfig)
                    }
                }
            }
            
            stage('Quality Gates') {
                steps {
                    evaluateQualityGates(finalConfig)
                }
            }
        }
        
        post {
            always {
                cleanupResources(finalConfig)
                archiveArtifacts artifacts: 'quality_gate_results.json', fingerprint: true, allowEmptyArchive: true
            }
            success {
                echo '[OK] Pipeline completed successfully! All quality gates passed.'
            }
            failure {
                echo '[ERROR] Pipeline failed! Quality gates not met.'
            }
            aborted {
                echo '[STOP] Pipeline was aborted.'
            }
        }
    }
}

return this