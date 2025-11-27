#!/usr/bin/env groovy

/**
 * Start FastAPI Microservices
 */
def call(Map config = [:]) {
    def services = config.services ?: [
        [name: 'user-service', port: 8002, dir: 'user-service'],
        [name: 'task-service', port: 8001, dir: 'task-service']
    ]
    def maxRetries = config.maxRetries ?: 5
    def retryDelay = config.retryDelay ?: 3
    
    script {
        echo "[SERVICES] Starting ${services.size()} FastAPI microservices..."
        
        services.each { service ->
            try {
                echo "[${service.name}] Starting service on port ${service.port}..."
                
                // Change to service directory and start
                dir(service.dir) {
                    // Start the service in background
                    sh """#!/bin/bash
                        export PYTHONPATH="\${PWD}:\${PYTHONPATH:-}"
                        export PYTHONUNBUFFERED=1
                        
                        echo "[${service.name}] Current directory: \$(pwd)"
                        echo "[${service.name}] Python path: \${PYTHONPATH}"
                        echo "[${service.name}] Starting FastAPI application..."
                        
                        # Kill any existing process on this port
                        lsof -ti tcp:${service.port} | xargs kill -9 2>/dev/null || true
                        
                        # Start the service
                        nohup python -m uvicorn app.main:app --host 0.0.0.0 --port ${service.port} --log-level info > ${service.name}.log 2>&1 &
                        
                        # Save the PID
                        echo \$! > ${service.name}.pid
                        
                        echo "[${service.name}] Service started with PID: \$(cat ${service.name}.pid)"
                        echo "[${service.name}] Log file: ${service.name}.log"
                    """
                }
                
                // Wait for service to be ready
                def retryCount = 0
                def isReady = false
                
                while (retryCount < maxRetries && !isReady) {
                    retryCount++
                    echo "[${service.name}] Health check attempt ${retryCount}/${maxRetries}..."
                    
                    try {
                        // Try to connect to the service
                        sh """#!/bin/bash
                            curl -f -s --connect-timeout 2 http://localhost:${service.port}/docs > /dev/null
                            if [ \$? -eq 0 ]; then
                                echo "[${service.name}] Service is responding on port ${service.port}"
                                exit 0
                            else
                                echo "[${service.name}] Service not ready yet (attempt ${retryCount})"
                                exit 1
                            fi
                        """
                        isReady = true
                    } catch (Exception e) {
                        echo "[${service.name}] Not ready yet: ${e.message}"
                        
                        if (retryCount < maxRetries) {
                            echo "[${service.name}] Waiting ${retryDelay} seconds before retry..."
                            sleep(retryDelay)
                        }
                    }
                }
                
                if (isReady) {
                    echo "[OK] ${service.name} is ready on port ${service.port}"
                    
                    // Display service logs for verification
                    dir(service.dir) {
                        try {
                            sh """#!/bin/bash
                                if [ -f "${service.name}.log" ]; then
                                    echo "[${service.name}] Recent log entries:"
                                    tail -10 ${service.name}.log
                                fi
                            """
                        } catch (Exception e) {
                            echo "[WARN] Could not read ${service.name} logs: ${e.message}"
                        }
                    }
                } else {
                    error "[ERROR] ${service.name} failed to start after ${maxRetries} attempts"
                }
                
            } catch (Exception e) {
                error "[ERROR] Failed to start ${service.name}: ${e.message}"
            }
        }
        
        echo "[OK] All ${services.size()} services are running and ready"
        
        // Show all running services
        try {
            sh """#!/bin/bash
                echo "=== Active Services Overview ==="
                for port in ${services.collect { it.port }.join(' ')}; do
                    if lsof -ti tcp:\$port > /dev/null 2>&1; then
                        echo "[ACTIVE] Port \$port is in use"
                        lsof -i tcp:\$port
                    else
                        echo "[ERROR] Port \$port is not active!"
                    fi
                done
                echo "================================"
            """
        } catch (Exception e) {
            echo "[WARN] Could not display service overview: ${e.message}"
        }
    }
}

return this