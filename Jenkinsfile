// Shared library temporarily disabled due to SCM configuration issues
// @Library('fastapi-microservice') _
// TODO: Configure shared library in Jenkins Global Tool Configuration

pipeline {
    agent any
    
    options {
        // Keep builds and artifacts for analysis
        buildDiscarder(logRotator(numToKeepStr: '10', artifactNumToKeepStr: '10'))
        
        // Set timeouts to prevent hanging builds  
        timeout(time: 30, unit: 'MINUTES')
        
        // Prevent concurrent builds of the same branch
        disableConcurrentBuilds()
    }
    
    environment {
        // Python configuration
        PYTHONUNBUFFERED = '1'
        PYTHONDONTWRITEBYTECODE = '1'
        PYTHONPATH = "${WORKSPACE}"
        
        // Test configuration
        PYTEST_CURRENT_TEST = ''
        
        // Jenkins display configuration
        JENKINS_NODE_COOKIE = 'dontKillMe'
    }
    
    stages {
        stage('Environment Setup') {
            steps {
                script {
                    try {
                        echo "[SETUP] Setting up build environment..."
                        echo "[BUILD] Build #${BUILD_NUMBER} started"
                        echo "[BUILD] Branch: ${env.BRANCH_NAME ?: env.GIT_BRANCH ?: 'main'}"
                        echo "[BUILD] Workspace: ${WORKSPACE}"
                        
                        // Run environment setup using modular script
                        sh './scripts/jenkins/environment-setup.sh'
                        
                    } catch (Exception e) {
                        echo "[ERROR] Environment Setup failed: ${e.message}"
                        echo "[DEBUG] This error occurred in Environment Setup stage"
                        throw e
                    }
                }
            }
        }
        
        stage('Start Services') {
            steps {
                script {
                    try {
                        echo "[SERVICES] Starting FastAPI microservices with modular script..."
                        
                        // Run service startup using modular script
                        sh './scripts/jenkins/start-services.sh'
                        
                    } catch (Exception e) {
                        echo "[ERROR] Start Services failed: ${e.message}"
                        echo "[DEBUG] This error occurred in Start Services stage"
                        echo "[DEBUG] Check service logs and port availability"
                        throw e
                    }
                }
            }
        }
        
        stage('Setup Test Tools') {
            steps {
                script {
                    try {
                        echo "[SETUP] Setting up test tools and reporting..."
                        
                        // Run test tools setup using modular script
                        sh './scripts/jenkins/setup-test-tools.sh'
                        
                        // Source the environment file to get Allure paths
                        def allureEnvFile = "${env.WORKSPACE}/jenkins-tools/allure-env.sh"
                        if (fileExists(allureEnvFile)) {
                            // Read environment variables from the script
                            def envContent = readFile(allureEnvFile)
                            def allureBinMatch = envContent =~ /export ALLURE_BIN="([^"]+)"/
                            def allureHomeMatch = envContent =~ /export ALLURE_HOME="([^"]+)"/
                            
                            if (allureBinMatch) {
                                env.ALLURE_BIN = allureBinMatch[0][1]
                            }
                            if (allureHomeMatch) {
                                env.ALLURE_HOME = allureHomeMatch[0][1]
                            }
                        }
                        
                        echo "[OK] Test tools setup completed"
                        echo "[INFO] Allure CLI available at: ${env.ALLURE_BIN ?: 'Not set'}"
                        
                    } catch (Exception e) {
                        echo "[WARN] Test tools setup failed: ${e.message}"
                        echo "[INFO] Pipeline will continue with basic reporting"
                        
                        // Set fallback environment variables
                        env.ALLURE_HOME = ""
                        env.ALLURE_BIN = ""
                    }
                }
            }
        }
        
        stage('API Tests') {
            steps {
                script {
                    try {
                        echo "[TESTS] Running API tests (excluding load tests) with JUnit XML and Allure reporting..."
                        
                        // Run API tests using modular script
                        sh './scripts/jenkins/run-api-tests.sh'
                        
                    } catch (Exception e) {
                        echo "[ERROR] API Tests failed: ${e.message}"
                        echo "[DEBUG] This error occurred in API Tests stage"
                        echo "[DEBUG] Check pytest execution, test files, and service connectivity"
                        throw e
                    }
                }
            }
        }
        
        stage('Load Tests') {
            steps {
                script {
                    try {
                        echo "[LOAD TEST] Running Locust comprehensive_test scenario..."
                        
                        // Run load tests using modular script
                        sh './scripts/jenkins/run-load-tests.sh'
                    } catch (Exception e) {
                        echo "[ERROR] Load Tests failed: ${e.message}"
                        echo "[DEBUG] This error occurred in Load Tests stage"
                        echo "[DEBUG] Check locust installation and service connectivity"
                        throw e
                    }
                }
            }
        }
        
        stage('Generate Allure Reports') {
            when {
                // Always generate Allure reports if allure-results exist
                expression { fileExists('allure-results') }
            }
            steps {
                script {
                    try {
                        echo "[ALLURE] Generating comprehensive Allure reports..."
                        
                        // Generate Allure reports using modular script
                        sh './scripts/jenkins/generate-allure-reports.sh'
                        
                    } catch (Exception e) {
                        echo "[WARN] Allure report generation failed: ${e.message}"
                        echo "[INFO] Test results will still be available via Jenkins plugin"
                    }
                }
            }
        }
    }
    
    post {
        always {
            script {
                try {
                    // 1. Publish JUnit Test Results (PRIMARY - most important for Jenkins)
                    if (fileExists('test-reports/junit-results.xml')) {
                        echo "[JUNIT] Publishing JUnit XML test results..."
                        
                        // Validate JUnit XML before publishing
                        def xmlContent = readFile('test-reports/junit-results.xml')
                        if (xmlContent.contains('<testsuites') || xmlContent.contains('<testsuite')) {
                            // Use junit step for test results publishing
                            junit testResults: 'test-reports/junit-results.xml', 
                                  allowEmptyResults: true,
                                  keepLongStdio: true,
                                  skipPublishingChecks: true
                            
                            echo "[OK] JUnit test results published successfully"
                        } else {
                            echo "[WARN] JUnit XML file exists but appears invalid"
                        }
                    } else {
                        echo "[WARN] JUnit XML file not found"
                    }
                    
                    // 2. Jenkins Performance Plugin Reporting
                    try {
                        if (fileExists('test-reports/load_test_results_stats.csv')) {
                            echo "[PERFORMANCE] Publishing Locust performance results via Jenkins Performance Plugin..."
                            perfReport(
                                sourceDataFiles: 'test-reports/load_test_results_stats.csv',
                                compareBuildPrevious: true,
                                configType: 'CSV',
                                errorFailedThreshold: 5,
                                errorUnstableThreshold: 2,
                                failBuildOnErrors: false
                            )
                            echo "[OK] Performance test results published via Jenkins Performance Plugin"
                        } else {
                            echo "[WARN] No Locust CSV results found for Jenkins Performance Plugin"
                        }
                    } catch (Exception e) {
                        echo "[WARN] Jenkins Performance Plugin not available or failed: ${e.message}"
                    }
                    
                    // 2b. Publish Comprehensive API Test Report
                    if (fileExists('test-reports/comprehensive_api_test_report.html')) {
                        publishHTML([
                            allowMissing: true,
                            alwaysLinkToLastBuild: true,
                            keepAll: true,
                            reportDir: 'test-reports',
                            reportFiles: 'comprehensive_api_test_report.html',
                            reportName: 'API Test Report',
                            reportTitles: "Comprehensive API Test Results - Build #${BUILD_NUMBER}"
                        ])
                        echo "[OK] Comprehensive API test report published"
                    }
                    
                    // 2c. Publish Enhanced API Test Report
                    if (fileExists('test-reports/enhanced_api_test_report.html')) {
                        publishHTML([
                            allowMissing: true,
                            alwaysLinkToLastBuild: true,
                            keepAll: true,
                            reportDir: 'test-reports',
                            reportFiles: 'enhanced_api_test_report.html',
                            reportName: 'Enhanced API Test Report',
                            reportTitles: "Enhanced API Test Details - Build #${BUILD_NUMBER}"
                        ])
                        echo "[OK] Enhanced API test report published"
                    }
                    
                    // 2d. Publish Comprehensive Load Test Report
                    if (fileExists('test-reports/comprehensive_load_test_report.html')) {
                        publishHTML([
                            allowMissing: true,
                            alwaysLinkToLastBuild: true,
                            keepAll: true,
                            reportDir: 'test-reports',
                            reportFiles: 'comprehensive_load_test_report.html',
                            reportName: 'Load Test Report',
                            reportTitles: "Comprehensive Load Test Results - Build #${BUILD_NUMBER}"
                        ])
                        echo "[OK] Comprehensive load test report published"
                    }
                    
                    // 3. Publish Coverage Reports
                    if (fileExists('test-reports/coverage/index.html')) {
                        publishHTML([
                            allowMissing: true,
                            alwaysLinkToLastBuild: true,
                            keepAll: true,
                            reportDir: 'test-reports/coverage',
                            reportFiles: 'index.html',
                            reportName: 'Code Coverage Report',
                            reportTitles: "Code Coverage - Build #${BUILD_NUMBER}"
                        ])
                        echo "[OK] Coverage report published"
                    }
                    
                    // 4. Performance Trends & Graphs
                    echo "[PERFORMANCE] Performance trends and graphs available in Jenkins Performance Plugin dashboard"
                    
                    // 5. Publish Allure Reports via Jenkins Plugin (complements dedicated Allure stage)
                    try {
                        if (fileExists('allure-results')) {
                            def allureResultsCount = sh(script: "find allure-results -name '*.json' -o -name '*.xml' | wc -l", returnStdout: true).trim()
                            if (allureResultsCount != "0") {
                                echo "[ALLURE] Publishing ${allureResultsCount} test results via Jenkins Allure plugin..."
                                
                                // Debug Allure installation before plugin call
                                def allurePath = env.ALLURE_BIN ?: "${WORKSPACE}/jenkins-tools/allure-2.24.0/bin/allure"
                                echo "[DEBUG] Using Allure path: ${allurePath}"
                                echo "[DEBUG] ALLURE_BIN environment variable: ${env.ALLURE_BIN}"
                                
                                // Generate Allure HTML report using modular script
                                sh "./scripts/jenkins/publish-allure-results.sh '${allurePath}'"
                                
                                // Try Jenkins plugin as secondary option (may fail due to installation detection)
                                try {
                                    echo "[ALLURE] Attempting Jenkins plugin integration..."
                                    allure([
                                        includeProperties: false,
                                        jdk: '',
                                        reportBuildPolicy: 'ALWAYS',
                                        results: [[path: 'allure-results']],
                                        disabled: false
                                    ])
                                    echo "[OK] Jenkins Allure plugin succeeded"
                                } catch (Exception pluginError) {
                                    echo "[WARN] Jenkins Allure plugin failed: ${pluginError.message}"
                                    echo "[INFO] HTML report is still available via archived artifacts"
                                }
                                echo "[OK] Allure Jenkins plugin report published"
                                echo "[INFO] View detailed reports in Jenkins Allure tab and archived HTML reports"
                                
                            } else {
                                echo "[SKIP] No Allure test results found for Jenkins plugin"
                            }
                        } else {
                            echo "[SKIP] allure-results directory not found"
                        }
                    } catch (Exception e) {
                        echo "[WARN] Allure Jenkins plugin failed: ${e.message}"
                        echo "[INFO] HTML reports may still be available from dedicated Allure stage"
                    }
                    
                    // 6. Archive all test artifacts and reports
                    echo "[ARCHIVE] Archiving test reports and artifacts..."
                    
                    // Archive test reports
                    archiveArtifacts artifacts: 'test-reports/**/*', fingerprint: true, allowEmptyArchive: true
                    
                    // Archive Allure results (raw data)
                    archiveArtifacts artifacts: 'allure-results/**/*', fingerprint: true, allowEmptyArchive: true
                    
                    // Archive Allure HTML reports (if generated)
                    if (fileExists('allure-report')) {
                        archiveArtifacts artifacts: 'allure-report/**/*', fingerprint: true, allowEmptyArchive: true
                        
                        echo "[OK] Allure HTML reports archived (available via Jenkins Allure plugin and artifacts)"
                    }
                    
                    // Archive Locust HTML reports and results
                    if (fileExists('test-reports')) {
                        // Archive HTML reports generated by Locust
                        def locustReports = sh(script: "find test-reports -name '*.html' | grep -E '(comprehensive|locust|load)' | head -5", returnStdout: true).trim()
                        if (locustReports) {
                            archiveArtifacts artifacts: 'test-reports/*.html', fingerprint: true, allowEmptyArchive: true
                            echo "[OK] Load test HTML reports archived as build artifacts"
                        } else {
                            echo "[INFO] No Locust HTML reports found to archive"
                        }
                        
                        // Archive CSV results
                        archiveArtifacts artifacts: 'test-reports/*stats*.csv', fingerprint: true, allowEmptyArchive: true
                        echo "[OK] Locust CSV results archived"
                    }
                    

                    
                    echo "[OK] All available test artifacts archived successfully"
                    
                    // 7. Update build description
                    try {
                        if (fileExists('test-reports/report.json')) {
                            def reportJson = readJSON file: 'test-reports/report.json'
                            def summary = reportJson.summary
                            if (summary) {
                                def total = summary.total ?: 0
                                def passed = summary.passed ?: 0
                                def failed = summary.failed ?: 0
                                
                                // Use Integer arithmetic to avoid BigDecimal issues
                                def passRate = 0
                                if (total > 0) {
                                    passRate = (passed * 100) / total as Integer
                                }
                                
                                currentBuild.description = "[TESTS] ${passed}/${total} passed (${passRate}%)"
                                if (failed > 0) {
                                    currentBuild.description += " [FAILED] ${failed} failed"
                                }
                            }
                        }
                    } catch (Exception e) {
                        echo "[WARN] Failed to update build description: ${e.message}"
                        currentBuild.description = "[TESTS] Results available in reports"
                    }
                    
                } catch (Exception e) {
                    echo "[WARN] Report publishing failed: ${e.message}"
                    echo "[DEBUG] Exception type: ${e.getClass().getName()}"
                    if (e.getMessage().contains("Math.round") || e.getMessage().contains("BigDecimal")) {
                        echo "[DEBUG] This appears to be a Groovy BigDecimal/Math.round issue"
                        echo "[DEBUG] Check the build description generation code"
                    }
                }
                
                // Always cleanup resources using modular script
                sh './scripts/jenkins/cleanup-resources.sh'
            }
        }
        
        success {
            echo "[SUCCESS] Pipeline completed successfully!"
            echo "[SUCCESS] Check the following reports:"
            echo "[SUCCESS] - API Test Report (HTML): Available in build artifacts"
            echo "[SUCCESS] - API Test Report (JUnit): Published to Jenkins test results"
            echo "[SUCCESS] - API Test Report (Allure): Available via Allure plugin or HTML artifact"
            echo "[SUCCESS] - Locust Comprehensive Test Report (HTML): Available in build artifacts and Jenkins HTML reports"
            echo "[SUCCESS] - Load Test CSV Results: Available in build artifacts"
            echo "[SUCCESS] - Code Coverage Report: Available in build artifacts"
        }
        
        failure {
            script {
                echo "[FAILURE] Pipeline failed - check console output for specific stage error"
                echo "[FAILURE] Look for these error patterns in the console output:"
                echo "[FAILURE] - [ERROR] Environment Setup failed: ..."
                echo "[FAILURE] - [ERROR] Start Services failed: ..."  
                echo "[FAILURE] - [ERROR] API Tests failed: ..."
                echo "[FAILURE] - [ERROR] Load Tests failed: ..."
                echo ""
                echo "[DEBUG] Checking for common failure indicators..."
                
                // Check if services started
                if (fileExists('user_service.pid')) {
                    echo "[DEBUG] ✓ User service PID file exists"
                } else {
                    echo "[DEBUG] ✗ User service PID file missing - service startup likely failed"
                }
                
                if (fileExists('task_service.pid')) {
                    echo "[DEBUG] ✓ Task service PID file exists"
                } else {
                    echo "[DEBUG] ✗ Task service PID file missing - service startup likely failed"
                }
                
                // Check if test reports were generated
                if (fileExists('test-reports/junit-results.xml')) {
                    echo "[DEBUG] ✓ JUnit results generated - API tests ran"
                } else {
                    echo "[DEBUG] ✗ No JUnit results - API tests likely failed to run"
                }
                
                if (fileExists('test-reports/load_test_results_stats.csv')) {
                    echo "[DEBUG] ✓ Load test results exist - load tests ran"
                } else {
                    echo "[DEBUG] ✗ No load test results - load tests likely failed to run"
                }
                
                echo "[FAILURE] Check the console output above for the specific [ERROR] message indicating which stage failed"
            }
        }
        
        unstable {
            echo "[UNSTABLE] Pipeline completed with issues:"
            echo "[UNSTABLE] - Some tests may have failed"
            echo "[UNSTABLE] - Quality gates may not have been met"
            echo "[UNSTABLE] - Check test reports and quality gate report for details"
        }
    }
}