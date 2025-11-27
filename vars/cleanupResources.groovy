#!/usr/bin/env groovy

/**
 * Cleanup Resources
 */
def call(Map config = [:]) {
    def services = config.services ?: [
        [name: 'user-service', port: 8002, dir: 'user-service'],
        [name: 'task-service', port: 8001, dir: 'task-service']
    ]
    def cleanupWorkspace = config.cleanupWorkspace ?: false
    def archiveLogs = config.archiveLogs != false
    
    script {
        echo "[CLEANUP] Starting resource cleanup..."
        
        try {
            // 1. Stop all running services
            echo "[CLEANUP] Stopping FastAPI services..."
            
            services.each { service ->
                try {
                    dir(service.dir) {
                        // Try to stop service gracefully using PID file
                        sh """#!/bin/bash
                            echo "[CLEANUP] Stopping ${service.name}..."
                            
                            # Stop using PID file if available
                            if [ -f "${service.name}.pid" ]; then
                                PID=\$(cat ${service.name}.pid)
                                if [ ! -z "\$PID" ] && kill -0 \$PID 2>/dev/null; then
                                    echo "[CLEANUP] Stopping ${service.name} (PID: \$PID)"
                                    kill \$PID
                                    
                                    # Wait for graceful shutdown
                                    for i in {1..5}; do
                                        if ! kill -0 \$PID 2>/dev/null; then
                                            echo "[OK] ${service.name} stopped gracefully"
                                            break
                                        fi
                                        echo "[CLEANUP] Waiting for ${service.name} to stop... (\$i/5)"
                                        sleep 1
                                    done
                                    
                                    # Force kill if still running
                                    if kill -0 \$PID 2>/dev/null; then
                                        echo "[CLEANUP] Force stopping ${service.name}"
                                        kill -9 \$PID
                                    fi
                                else
                                    echo "[CLEANUP] ${service.name} PID file exists but process not running"
                                fi
                                rm -f ${service.name}.pid
                            else
                                echo "[CLEANUP] No PID file found for ${service.name}"
                            fi
                            
                            # Kill any process using the service port
                            if lsof -ti tcp:${service.port} >/dev/null 2>&1; then
                                echo "[CLEANUP] Killing processes on port ${service.port}"
                                lsof -ti tcp:${service.port} | xargs kill -9 2>/dev/null || true
                            fi
                            
                            echo "[OK] ${service.name} cleanup completed"
                        """
                    }
                } catch (Exception e) {
                    echo "[WARN] Could not stop ${service.name}: ${e.message}"
                }
            }
            
            // 2. Archive service logs if requested
            if (archiveLogs) {
                echo "[CLEANUP] Archiving service logs..."
                
                services.each { service ->
                    try {
                        dir(service.dir) {
                            if (fileExists("${service.name}.log")) {
                                sh """#!/bin/bash
                                    echo "[CLEANUP] Archiving ${service.name}.log..."
                                    
                                    # Copy log to test-reports directory
                                    mkdir -p ../test-reports/service-logs
                                    cp ${service.name}.log ../test-reports/service-logs/${service.name}-build-${BUILD_NUMBER}.log
                                    
                                    # Show last few lines of the log
                                    echo "[LOG] Last 20 lines of ${service.name}.log:"
                                    tail -20 ${service.name}.log
                                """
                                echo "[OK] ${service.name} logs archived"
                            } else {
                                echo "[INFO] No log file found for ${service.name}"
                            }
                        }
                    } catch (Exception e) {
                        echo "[WARN] Could not archive logs for ${service.name}: ${e.message}"
                    }
                }
                
                // Archive all service logs
                try {
                    archiveArtifacts artifacts: 'test-reports/service-logs/*.log', 
                                   fingerprint: true, 
                                   allowEmptyArchive: true
                    echo "[OK] All service logs archived"
                } catch (Exception e) {
                    echo "[WARN] Could not archive service logs: ${e.message}"
                }
            }
            
            // 3. Clean up temporary files
            echo "[CLEANUP] Cleaning up temporary files..."
            
            sh """#!/bin/bash
                echo "[CLEANUP] Removing temporary files..."
                
                # Clean up Python cache files
                find . -type d -name "__pycache__" -exec rm -rf {} + 2>/dev/null || true
                find . -type f -name "*.pyc" -delete 2>/dev/null || true
                find . -type f -name "*.pyo" -delete 2>/dev/null || true
                
                # Clean up pytest cache
                find . -type d -name ".pytest_cache" -exec rm -rf {} + 2>/dev/null || true
                
                # Clean up coverage files (keep reports but remove temp files)
                find . -name ".coverage*" -not -path "./test-reports/*" -delete 2>/dev/null || true
                
                # Clean up service PID files
                find . -name "*.pid" -delete 2>/dev/null || true
                
                echo "[OK] Temporary files cleaned up"
            """
            
            // 4. Show final resource status
            echo "[CLEANUP] Checking final resource status..."
            
            sh """#!/bin/bash
                echo "=== Final Resource Status ==="
                
                # Check if any services are still running
                for port in ${services.collect { it.port }.join(' ')}; do
                    if lsof -ti tcp:\$port >/dev/null 2>&1; then
                        echo "[WARN] Port \$port is still in use:"
                        lsof -i tcp:\$port
                    else
                        echo "[OK] Port \$port is free"
                    fi
                done
                
                # Show disk usage of test reports
                if [ -d "test-reports" ]; then
                    echo "[INFO] Test reports directory size:"
                    du -sh test-reports/
                    echo "[INFO] Test reports file count:"
                    find test-reports/ -type f | wc -l
                fi
                
                # Show Python processes (should be minimal)
                echo "[INFO] Python processes:"
                ps aux | grep python | grep -v grep || echo "No Python processes found"
                
                echo "============================"
            """
            
            // 5. Optional workspace cleanup
            if (cleanupWorkspace) {
                echo "[CLEANUP] Performing workspace cleanup..."
                
                sh """#!/bin/bash
                    echo "[CLEANUP] Cleaning workspace (keeping essential files)..."
                    
                    # Remove build artifacts but keep source and reports
                    rm -rf build/ dist/ *.egg-info/ 2>/dev/null || true
                    
                    # Clean up any remaining lock files
                    find . -name "*.lock" -not -path "./test-reports/*" -delete 2>/dev/null || true
                    
                    echo "[OK] Workspace cleanup completed"
                """
            }
            
            // 6. Generate cleanup summary
            def cleanupSummary = [
                timestamp: new Date().toString(),
                build_number: BUILD_NUMBER,
                services_stopped: services.size(),
                logs_archived: archiveLogs,
                workspace_cleaned: cleanupWorkspace,
                cleanup_successful: true
            ]
            
            writeFile file: 'test-reports/cleanup_summary.json', 
                     text: groovy.json.JsonBuilder(cleanupSummary).toPrettyString()
            
            echo "[OK] Resource cleanup completed successfully"
            echo "[SUMMARY] Stopped ${services.size()} services, logs archived: ${archiveLogs}, workspace cleaned: ${cleanupWorkspace}"
            
        } catch (Exception e) {
            echo "[ERROR] Cleanup failed: ${e.message}"
            
            // Try emergency cleanup
            try {
                echo "[EMERGENCY] Attempting emergency cleanup..."
                
                sh """#!/bin/bash
                    echo "[EMERGENCY] Killing any remaining Python processes..."
                    pkill -f "uvicorn.*app.main:app" 2>/dev/null || true
                    
                    echo "[EMERGENCY] Freeing up service ports..."
                    for port in ${services.collect { it.port }.join(' ')}; do
                        lsof -ti tcp:\$port | xargs kill -9 2>/dev/null || true
                    done
                    
                    echo "[EMERGENCY] Emergency cleanup completed"
                """
                
            } catch (Exception emergencyError) {
                echo "[WARN] Emergency cleanup also failed: ${emergencyError.message}"
            }
            
            // Create error summary
            def errorSummary = [
                timestamp: new Date().toString(),
                build_number: BUILD_NUMBER,
                cleanup_successful: false,
                error: e.message
            ]
            
            writeFile file: 'test-reports/cleanup_summary.json', 
                     text: groovy.json.JsonBuilder(errorSummary).toPrettyString()
        }
    }
}

return this