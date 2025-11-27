#!/usr/bin/env groovy

/**
 * Publish Load Test Reports
 */
def call(Map config = [:]) {
    script {
        echo "[LOAD TEST REPORTS] Publishing load test reports and artifacts..."
        
        try {
            // 1. Publish main load test HTML report
            if (fileExists('test-reports/load_test_report.html')) {
                try {
                    publishHTML([
                        allowMissing: false,
                        alwaysLinkToLastBuild: true,
                        keepAll: true,
                        reportDir: 'test-reports',
                        reportFiles: 'load_test_report.html',
                        reportName: 'Load Test Report',
                        reportTitles: "Load Test Results - Build #${BUILD_NUMBER}",
                        includes: '**/*'
                    ])
                    echo "[OK] Load test HTML report published"
                } catch (Exception e) {
                    echo "[WARN] Could not publish load test HTML report: ${e.message}"
                }
            } else {
                echo "[WARN] Load test HTML report not found"
            }
            
            // 2. Process and display load test summary
            if (fileExists('test-reports/load_test_summary.json')) {
                try {
                    def loadSummary = readJSON file: 'test-reports/load_test_summary.json'
                    
                    echo "[LOAD TEST SUMMARY]"
                    echo "  Duration: ${loadSummary.duration_seconds ?: 'N/A'} seconds"
                    echo "  Max Users: ${loadSummary.max_users ?: 'N/A'}"
                    echo "  Total Requests: ${loadSummary.total_requests ?: 0}"
                    echo "  Failed Requests: ${loadSummary.failed_requests ?: 0}"
                    echo "  Success Rate: ${loadSummary.success_rate ?: 0}%"
                    echo "  Avg Response Time: ${loadSummary.avg_response_time ?: 'N/A'}ms"
                    echo "  Target URL: ${loadSummary.target_url ?: 'N/A'}"
                    
                    // Update build description with load test info
                    def loadTestDesc = "[LOAD] ${loadSummary.total_requests ?: 0} req, ${loadSummary.success_rate ?: 0}% success"
                    
                    if (currentBuild.description) {
                        currentBuild.description += " | ${loadTestDesc}"
                    } else {
                        currentBuild.description = loadTestDesc
                    }
                    
                } catch (Exception e) {
                    echo "[WARN] Could not process load test summary: ${e.message}"
                }
            }
            
            // 3. Archive load test CSV results if available
            if (fileExists('test-reports/load_test_results_stats.csv')) {
                try {
                    echo "[LOAD TEST] Archiving detailed CSV results..."
                    
                    // Show a preview of the CSV data
                    sh """#!/bin/bash
                        echo "[LOAD TEST] CSV Results Preview:"
                        head -20 test-reports/load_test_results_stats.csv || echo "Could not preview CSV"
                    """
                    
                    archiveArtifacts artifacts: 'test-reports/load_test_results*.csv', 
                                   fingerprint: true, 
                                   allowEmptyArchive: true
                                   
                    echo "[OK] Load test CSV results archived"
                } catch (Exception e) {
                    echo "[WARN] Could not archive CSV results: ${e.message}"
                }
            }
            
            // 4. Archive load test logs
            if (fileExists('test-reports/load_test.log')) {
                try {
                    archiveArtifacts artifacts: 'test-reports/load_test.log', 
                                   fingerprint: true, 
                                   allowEmptyArchive: true
                                   
                    echo "[OK] Load test logs archived"
                } catch (Exception e) {
                    echo "[WARN] Could not archive load test logs: ${e.message}"
                }
            }
            
            // 5. Create load test trend data (if multiple builds exist)
            try {
                sh """#!/bin/bash
                    cd test-reports
                    
                    # Create a trend data entry for this build
                    echo "[LOAD TEST] Creating trend data entry..."
                    
                    python3 << 'EOF'
import json
import os
from datetime import datetime

try:
    # Load current build's load test summary
    summary_file = "load_test_summary.json"
    trend_file = "load_test_trend.json"
    
    if os.path.exists(summary_file):
        with open(summary_file, 'r') as f:
            current_data = json.load(f)
        
        # Create trend entry
        trend_entry = {
            "build_number": "${BUILD_NUMBER}",
            "timestamp": datetime.now().isoformat(),
            "total_requests": current_data.get("total_requests", 0),
            "success_rate": current_data.get("success_rate", 0),
            "avg_response_time": current_data.get("avg_response_time", 0),
            "max_users": current_data.get("max_users", 0),
            "duration_seconds": current_data.get("duration_seconds", 0)
        }
        
        # Load existing trend data or create new
        trend_data = []
        if os.path.exists(trend_file):
            try:
                with open(trend_file, 'r') as f:
                    trend_data = json.load(f)
            except:
                trend_data = []
        
        # Add current entry
        trend_data.append(trend_entry)
        
        # Keep only last 50 builds
        trend_data = trend_data[-50:]
        
        # Save trend data
        with open(trend_file, 'w') as f:
            json.dump(trend_data, f, indent=2)
        
        print(f"[OK] Trend data updated with build ${BUILD_NUMBER}")
        
    else:
        print("[WARN] No load test summary found for trend analysis")
        
except Exception as e:
    print(f"[WARN] Could not create trend data: {e}")
EOF
                """
            } catch (Exception e) {
                echo "[WARN] Could not create load test trend data: ${e.message}"
            }
            
            // 6. Generate load test performance insights
            try {
                sh """#!/bin/bash
                    cd test-reports
                    
                    echo "[LOAD TEST] Generating performance insights..."
                    
                    python3 << 'EOF'
import json
import os

try:
    summary_file = "load_test_summary.json"
    insights_file = "load_test_insights.json"
    
    if os.path.exists(summary_file):
        with open(summary_file, 'r') as f:
            data = json.load(f)
        
        # Generate insights
        insights = {
            "performance_grade": "unknown",
            "recommendations": [],
            "alerts": [],
            "summary": {}
        }
        
        success_rate = data.get("success_rate", 0)
        avg_response_time = data.get("avg_response_time", 0)
        total_requests = data.get("total_requests", 0)
        
        # Performance grading
        if success_rate >= 99 and avg_response_time < 100:
            insights["performance_grade"] = "excellent"
        elif success_rate >= 95 and avg_response_time < 500:
            insights["performance_grade"] = "good"
        elif success_rate >= 90 and avg_response_time < 1000:
            insights["performance_grade"] = "fair"
        else:
            insights["performance_grade"] = "poor"
        
        # Generate recommendations
        if success_rate < 95:
            insights["alerts"].append(f"Low success rate: {success_rate}%")
            insights["recommendations"].append("Investigate error responses and server capacity")
        
        if avg_response_time > 500:
            insights["alerts"].append(f"High response time: {avg_response_time}ms")
            insights["recommendations"].append("Consider optimizing application performance or scaling resources")
        
        if total_requests < 100:
            insights["recommendations"].append("Consider running longer load tests for more comprehensive results")
        
        if not insights["recommendations"]:
            insights["recommendations"].append("Performance looks good! Consider testing with higher load")
        
        insights["summary"] = {
            "grade": insights["performance_grade"],
            "success_rate": success_rate,
            "avg_response_time": avg_response_time,
            "total_requests": total_requests,
            "alert_count": len(insights["alerts"])
        }
        
        # Save insights
        with open(insights_file, 'w') as f:
            json.dump(insights, f, indent=2)
        
        print(f"[OK] Load test insights generated - Grade: {insights['performance_grade']}")
        
        # Print summary
        print(f"[INSIGHTS] Performance Grade: {insights['performance_grade'].upper()}")
        if insights["alerts"]:
            for alert in insights["alerts"]:
                print(f"[ALERT] {alert}")
        for rec in insights["recommendations"]:
            print(f"[RECOMMENDATION] {rec}")
    
except Exception as e:
    print(f"[WARN] Could not generate performance insights: {e}")
EOF
                """
            } catch (Exception e) {
                echo "[WARN] Could not generate performance insights: ${e.message}"
            }
            
            echo "[OK] Load test report publishing completed"
            
        } catch (Exception e) {
            echo "[ERROR] Failed to publish load test reports: ${e.message}"
            // Don't fail the build for report publishing issues
        }
    }
}

return this