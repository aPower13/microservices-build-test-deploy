#!/usr/bin/env groovy

/**
 * Evaluate Quality Gates and Test Results
 */
def call(Map config = [:]) {
    def minPassRate = config.minPassRate ?: 80
    def maxFailures = config.maxFailures ?: 5
    def requireAllServices = config.requireAllServices != false
    def failOnQualityGate = config.failOnQualityGate != false
    
    script {
        echo "[QUALITY] Evaluating quality gates and test results..."
        echo "[CONFIG] Min pass rate: ${minPassRate}%, Max failures: ${maxFailures}"
        
        def qualityResult = [
            passed: true,
            issues: [],
            metrics: [:]
        ]
        
        try {
            // 1. Check JUnit test results
            if (fileExists('test-reports/junit-results.xml')) {
                echo "[QUALITY] Analyzing JUnit test results..."
                
                def junitContent = readFile('test-reports/junit-results.xml')
                
                // Parse basic metrics from XML
                def testsuites = junitContent =~ /<testsuites.*?tests="(\d+)".*?failures="(\d+)".*?errors="(\d+)"/
                if (testsuites) {
                    def totalTests = testsuites[0][1] as Integer
                    def failures = testsuites[0][2] as Integer  
                    def errors = testsuites[0][3] as Integer
                    def totalFailures = failures + errors
                    def passRate = totalTests > 0 ? ((totalTests - totalFailures) * 100 / totalTests) : 0
                    
                    qualityResult.metrics.junit = [
                        total_tests: totalTests,
                        failures: totalFailures,
                        pass_rate: Math.round(passRate * 100) / 100
                    ]
                    
                    echo "[JUNIT] Tests: ${totalTests}, Failures: ${totalFailures}, Pass Rate: ${passRate}%"
                    
                    // Check quality gates
                    if (passRate < minPassRate) {
                        qualityResult.passed = false
                        qualityResult.issues << "JUnit pass rate (${passRate}%) below minimum (${minPassRate}%)"
                    }
                    
                    if (totalFailures > maxFailures) {
                        qualityResult.passed = false
                        qualityResult.issues << "JUnit failures (${totalFailures}) exceed maximum (${maxFailures})"
                    }
                }
            } else {
                echo "[WARN] JUnit results not found"
            }
            
            // 2. Check enhanced test analytics
            if (fileExists('test-reports/jenkins_summary.json')) {
                echo "[QUALITY] Analyzing enhanced test analytics..."
                
                def summary = readJSON file: 'test-reports/jenkins_summary.json'
                
                qualityResult.metrics.analytics = [
                    total_tests: summary.total_tests ?: 0,
                    passed_tests: summary.passed_tests ?: 0,
                    pass_rate: summary.pass_rate ?: 0,
                    services_tested: summary.services_tested ?: 0
                ]
                
                def passRate = summary.pass_rate ?: 0
                def totalTests = summary.total_tests ?: 0
                def failedTests = totalTests - (summary.passed_tests ?: 0)
                
                echo "[ANALYTICS] Tests: ${totalTests}, Pass Rate: ${passRate}%, Services: ${summary.services_tested}"
                
                // Check quality gates
                if (passRate < minPassRate) {
                    qualityResult.passed = false
                    qualityResult.issues << "Analytics pass rate (${passRate}%) below minimum (${minPassRate}%)"
                }
                
                if (failedTests > maxFailures) {
                    qualityResult.passed = false
                    qualityResult.issues << "Analytics failures (${failedTests}) exceed maximum (${maxFailures})"
                }
                
                if (requireAllServices && (summary.services_tested ?: 0) < 2) {
                    qualityResult.passed = false
                    qualityResult.issues << "Not all services tested (found ${summary.services_tested}, expected 2+)"
                }
            } else {
                echo "[WARN] Enhanced analytics summary not found"
            }
            
            // 3. Check load test results (if available)
            if (fileExists('test-reports/load_test_summary.json')) {
                echo "[QUALITY] Analyzing load test results..."
                
                def loadSummary = readJSON file: 'test-reports/load_test_summary.json'
                
                qualityResult.metrics.load_test = [
                    total_requests: loadSummary.total_requests ?: 0,
                    success_rate: loadSummary.success_rate ?: 0,
                    avg_response_time: loadSummary.avg_response_time ?: 0
                ]
                
                def successRate = loadSummary.success_rate ?: 0
                def avgResponseTime = loadSummary.avg_response_time ?: 0
                
                echo "[LOAD TEST] Requests: ${loadSummary.total_requests}, Success Rate: ${successRate}%, Avg Response: ${avgResponseTime}ms"
                
                // Check load test quality gates
                if (successRate < 95) {
                    qualityResult.issues << "Load test success rate (${successRate}%) below 95%"
                }
                
                if (avgResponseTime > 1000) {
                    qualityResult.issues << "Load test avg response time (${avgResponseTime}ms) above 1000ms"
                }
            } else {
                echo "[INFO] Load test results not available (optional)"
            }
            
            // 4. Generate quality gate report
            def reportContent = """
<!DOCTYPE html>
<html>
<head>
    <title>Quality Gate Report</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 20px; }
        .header { background-color: #f8f9fa; padding: 15px; border-radius: 5px; margin-bottom: 20px; }
        .passed { color: #28a745; font-weight: bold; }
        .failed { color: #dc3545; font-weight: bold; }
        .warning { color: #ffc107; font-weight: bold; }
        .metric { margin: 10px 0; padding: 10px; background-color: #f8f9fa; border-left: 4px solid #007bff; }
        .issue { margin: 5px 0; padding: 8px; background-color: #f8d7da; border-left: 4px solid #dc3545; }
        table { width: 100%; border-collapse: collapse; margin: 15px 0; }
        th, td { border: 1px solid #dee2e6; padding: 8px; text-align: left; }
        th { background-color: #e9ecef; }
    </style>
</head>
<body>
    <div class="header">
        <h1>Quality Gate Report</h1>
        <p><strong>Build:</strong> ${BUILD_NUMBER} | <strong>Status:</strong> <span class="${qualityResult.passed ? 'passed' : 'failed'}">${qualityResult.passed ? 'PASSED' : 'FAILED'}</span></p>
    </div>
    
    <h2>Quality Gate Configuration</h2>
    <table>
        <tr><th>Gate</th><th>Threshold</th><th>Status</th></tr>
        <tr><td>Minimum Pass Rate</td><td>${minPassRate}%</td><td>Configured</td></tr>
        <tr><td>Maximum Failures</td><td>${maxFailures}</td><td>Configured</td></tr>
        <tr><td>Require All Services</td><td>${requireAllServices}</td><td>Configured</td></tr>
    </table>
    
    <h2>Test Metrics</h2>
"""
            
            qualityResult.metrics.each { key, metrics ->
                reportContent += "<div class='metric'><h3>${key.toUpperCase()}</h3>"
                metrics.each { metricKey, value ->
                    reportContent += "<p><strong>${metricKey}:</strong> ${value}</p>"
                }
                reportContent += "</div>"
            }
            
            if (qualityResult.issues) {
                reportContent += "<h2>Quality Gate Issues</h2>"
                qualityResult.issues.each { issue ->
                    reportContent += "<div class='issue'>${issue}</div>"
                }
            } else {
                reportContent += "<div class='metric'><h2 class='passed'>All Quality Gates Passed!</h2></div>"
            }
            
            reportContent += """
    <h2>Summary</h2>
    <p>Generated on: ${new Date()}</p>
    <p>Jenkins Build: ${BUILD_NUMBER}</p>
</body>
</html>
"""
            
            writeFile file: 'test-reports/quality_gate_report.html', text: reportContent
            
            // 5. Update build status
            def statusMessage
            if (qualityResult.passed) {
                statusMessage = "[QUALITY GATE PASSED] All quality criteria met"
                echo "[OK] ${statusMessage}"
            } else {
                statusMessage = "[QUALITY GATE FAILED] ${qualityResult.issues.size()} issues found"
                echo "[FAILED] ${statusMessage}"
                qualityResult.issues.each { issue ->
                    echo "[ISSUE] ${issue}"
                }
            }
            
            // 6. Save quality gate results for other stages
            def qualityJson = [
                passed: qualityResult.passed,
                issues: qualityResult.issues,
                metrics: qualityResult.metrics,
                timestamp: new Date().toString(),
                build_number: BUILD_NUMBER
            ]
            
            writeFile file: 'test-reports/quality_gate_results.json', text: groovy.json.JsonBuilder(qualityJson).toPrettyString()
            
            // 7. Decide if pipeline should fail
            if (!qualityResult.passed && failOnQualityGate) {
                currentBuild.result = 'UNSTABLE'
                error "[QUALITY GATE] Pipeline failed quality gates: ${qualityResult.issues.join(', ')}"
            } else if (!qualityResult.passed) {
                currentBuild.result = 'UNSTABLE'
                echo "[WARN] Quality gates failed but pipeline continues (failOnQualityGate=false)"
            }
            
            return qualityResult.passed
            
        } catch (Exception e) {
            echo "[ERROR] Quality gate evaluation failed: ${e.message}"
            
            // Create error report
            writeFile file: 'test-reports/quality_gate_report.html', text: """
<!DOCTYPE html>
<html>
<head><title>Quality Gate Report - Error</title></head>
<body>
    <h1 style="color: red;">Quality Gate Evaluation Failed</h1>
    <p>Error: ${e.message}</p>
    <p>Build: ${BUILD_NUMBER}</p>
    <p>Timestamp: ${new Date()}</p>
</body>
</html>
"""
            
            if (failOnQualityGate) {
                throw e
            } else {
                echo "[WARN] Quality gate evaluation failed but pipeline continues"
                return false
            }
        }
    }
}

return this