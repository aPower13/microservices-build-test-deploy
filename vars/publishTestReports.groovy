#!/usr/bin/env groovy

/**
 * Publish Test Reports - JUnit, HTML, Allure, Coverage
 */
def call(Map config = [:]) {
    script {
        // 1. Publish JUnit Test Results (FIRST - most important for Jenkins)
        if (config.enableJUnitReports != false) {
            try {
                echo "[JUNIT] Publishing JUnit test results..."
                
                // Check if JUnit XML exists and is valid
                def junitFile = "${WORKSPACE}/test-reports/junit-results.xml"
                if (fileExists('test-reports/junit-results.xml')) {
                    // Validate JUnit XML before publishing
                    def xmlContent = readFile('test-reports/junit-results.xml')
                    if (xmlContent.contains('<testsuites') || xmlContent.contains('<testsuite')) {
                        publishTestResults(
                            testResultsPattern: 'test-reports/junit-results.xml',
                            mergeRegressions: false,
                            failOnError: false
                        )
                        echo "[OK] JUnit test results published successfully"
                        
                        // Also publish using junit step for compatibility
                        junit testResults: 'test-reports/junit-results.xml', 
                              allowEmptyResults: true,
                              keepLongStdio: true,
                              skipPublishingChecks: true
                        
                    } else {
                        echo "[WARN] JUnit XML file exists but appears invalid"
                    }
                } else {
                    echo "[WARN] JUnit XML file not found at: ${junitFile}"
                }
            } catch (Exception e) {
                echo "[WARN] Could not publish JUnit results: ${e.message}"
            }
        }
        
        // 2. Publish HTML Test Reports
        try {
            publishHTML([
                allowMissing: false,
                alwaysLinkToLastBuild: true,
                keepAll: true,
                reportDir: 'test-reports',
                reportFiles: 'comprehensive_api_test_report.html',
                reportName: 'API Test Report (HTML)',
                reportTitles: "API Test Results - Build #${BUILD_NUMBER}"
            ])
            echo "[OK] Main HTML test report published"
        } catch (Exception e) {
            echo "[WARN] Could not publish main HTML report: ${e.message}"
        }
        
        // 3. Publish Service-specific reports if they exist
        if (fileExists('test-reports/user_service_report.html')) {
            try {
                publishHTML([
                    allowMissing: true,
                    alwaysLinkToLastBuild: true,
                    keepAll: true,
                    reportDir: 'test-reports',
                    reportFiles: 'user_service_report.html',
                    reportName: 'User Service Report',
                    reportTitles: "User Service Test Report - Build #${BUILD_NUMBER}"
                ])
                echo "[OK] User Service HTML report published"
            } catch (Exception e) {
                echo "[WARN] Could not publish User Service report: ${e.message}"
            }
        }
        
        if (fileExists('test-reports/task_service_report.html')) {
            try {
                publishHTML([
                    allowMissing: true,
                    alwaysLinkToLastBuild: true,
                    keepAll: true,
                    reportDir: 'test-reports',
                    reportFiles: 'task_service_report.html',
                    reportName: 'Task Service Report',
                    reportTitles: "Task Service Test Report - Build #${BUILD_NUMBER}"
                ])
                echo "[OK] Task Service HTML report published"
            } catch (Exception e) {
                echo "[WARN] Could not publish Task Service report: ${e.message}"
            }
        }
        
        // 4. Publish Coverage Reports
        if (config.enableCoverage != false && fileExists('test-reports/coverage')) {
            try {
                publishHTML([
                    allowMissing: true,
                    alwaysLinkToLastBuild: true,
                    keepAll: true,
                    reportDir: 'test-reports/coverage',
                    reportFiles: 'index.html',
                    reportName: 'Code Coverage Report',
                    reportTitles: "Code Coverage - Build #${BUILD_NUMBER}"
                ])
                echo "[OK] Code coverage report published"
            } catch (Exception e) {
                echo "[WARN] Could not publish coverage report: ${e.message}"
            }
        }
        
        // 5. Publish Allure Reports
        if (config.enableAllureReports != false) {
            try {
                // Try Jenkins Allure plugin first
                try {
                    allure([
                        includeProperties: false,
                        jdk: '',
                        properties: [
                            [key: 'allure.issues.tracker.pattern', value: 'https://github.com/issues/%s'],
                            [key: 'allure.tests.management.pattern', value: 'https://github.com/tests/%s']
                        ],
                        reportBuildPolicy: 'ALWAYS',
                        results: [[path: 'allure-results']]
                    ])
                    echo "[OK] Allure report published via Jenkins plugin"
                } catch (Exception e) {
                    echo "[WARN] Jenkins Allure plugin not available: ${e.message}"
                    
                    // Fallback: Publish manually generated Allure report
                    if (fileExists('allure-report')) {
                        publishHTML([
                            allowMissing: false,
                            alwaysLinkToLastBuild: true,
                            keepAll: true,
                            reportDir: 'allure-report',
                            reportFiles: 'index.html',
                            reportName: 'Allure Test Report',
                            reportTitles: "Allure Report - Build #${BUILD_NUMBER}",
                            includes: '**/*',
                            escapeUnderscores: false
                        ])
                        echo "[OK] Allure report published as HTML"
                    }
                }
            } catch (Exception e) {
                echo "[WARN] Could not publish Allure reports: ${e.message}"
            }
        }
        
        // 6. Update Build Description with Test Results
        try {
            if (fileExists('test-reports/jenkins_summary.json')) {
                def summary = readJSON file: 'test-reports/jenkins_summary.json'
                def total = summary.total_tests ?: 0
                def passed = summary.passed_tests ?: 0
                def failed = total - passed
                def passRateInt = Math.round(summary.pass_rate ?: 0)
                
                def buildDesc = "[OK] ${passed}/${total} tests passed (${passRateInt}%)"
                if (failed > 0) {
                    buildDesc += " [ERROR] ${failed} failed"
                }
                
                currentBuild.description = buildDesc
                echo "[STATS] Build description updated: ${buildDesc}"
            } else {
                echo "[STATS] Setting fallback build description"
                currentBuild.description = "[STATS] Test reports generated - check artifacts"
            }
        } catch (Exception e) {
            echo "[WARN] Could not update build description: ${e.message}"
        }
        
        // 7. Archive Test Artifacts
        archiveArtifacts artifacts: 'test-reports/**/*', fingerprint: true, allowEmptyArchive: true
        archiveArtifacts artifacts: 'allure-results/**/*', fingerprint: true, allowEmptyArchive: true
        archiveArtifacts artifacts: 'allure-report/**/*', fingerprint: true, allowEmptyArchive: true
    }
}

return this