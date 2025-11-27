#!/usr/bin/env groovy

/**
 * Setup Allure CLI
 */
def call(Map config = [:]) {
    def allureVersion = config.version ?: '2.24.0'
    // Use workspace directory instead of /tmp for better persistence in Jenkins
    def installDir = config.installDir ?: "${env.WORKSPACE}/tools/allure"
    
    script {
        try {
            echo "[ALLURE] Setting up Allure CLI version ${allureVersion}..."
            
            // Check if Allure is already installed and working
            def allureExists = false
            try {
                sh """#!/bin/bash
                    if command -v allure >/dev/null 2>&1; then
                        echo "[ALLURE] Found existing allure installation:"
                        allure --version
                        exit 0
                    else
                        echo "[ALLURE] Allure not found in PATH"
                        exit 1
                    fi
                """
                allureExists = true
                echo "[OK] Allure CLI already available"
            } catch (Exception e) {
                echo "[ALLURE] Need to install Allure CLI: ${e.message}"
            }
            
            if (!allureExists) {
                // Install Allure CLI
                sh """#!/bin/bash
                    set -e
                    
                    echo "[ALLURE] Installing Allure CLI ${allureVersion}..."
                    echo "[ALLURE] Installation directory: ${installDir}"
                    
                    # Create installation directory with proper error handling
                    if ! mkdir -p "${installDir}"; then
                        echo "[ERROR] Failed to create installation directory: ${installDir}"
                        exit 1
                    fi
                    
                    cd "${installDir}"
                    echo "[ALLURE] Working in directory: \$(pwd)"
                    
                    # Download Allure CLI
                    ALLURE_URL="https://github.com/allure-framework/allure2/releases/download/${allureVersion}/allure-${allureVersion}.tgz"
                    echo "[ALLURE] Downloading from: \$ALLURE_URL"
                    
                    if ! curl -L -o allure-${allureVersion}.tgz "\$ALLURE_URL"; then
                        echo "[ERROR] Failed to download Allure CLI"
                        exit 1
                    fi
                    
                    # Extract with error handling
                    echo "[ALLURE] Extracting archive..."
                    if ! tar -xzf allure-${allureVersion}.tgz; then
                        echo "[ERROR] Failed to extract Allure CLI archive"
                        exit 1
                    fi
                    
                    # Verify extraction
                    if [ ! -d "allure-${allureVersion}" ]; then
                        echo "[ERROR] Allure directory not found after extraction"
                        ls -la
                        exit 1
                    fi
                    
                    # Verify binary exists
                    ALLURE_BIN_PATH="${installDir}/allure-${allureVersion}/bin/allure"
                    if [ ! -f "\$ALLURE_BIN_PATH" ]; then
                        echo "[ERROR] Allure binary not found at expected path: \$ALLURE_BIN_PATH"
                        find "${installDir}" -name "allure" -type f 2>/dev/null || true
                        exit 1
                    fi
                    
                    # Make binary executable
                    chmod +x "\$ALLURE_BIN_PATH"
                    
                    # Verify installation
                    echo "[ALLURE] Verifying installation..."
                    "\$ALLURE_BIN_PATH" --version
                    
                    echo "[OK] Allure CLI ${allureVersion} installed successfully at ${installDir}/allure-${allureVersion}"
                """
                
                // Set environment variables (more reliable than PATH in Jenkins)
                env.ALLURE_HOME = "${installDir}/allure-${allureVersion}"
                env.ALLURE_BIN = "${installDir}/allure-${allureVersion}/bin/allure"
                
                // Also update PATH for compatibility
                env.PATH = "${installDir}/allure-${allureVersion}/bin:${env.PATH}"
                
                echo "[ALLURE] Environment variables set:"
                echo "[ENV] ALLURE_HOME=${env.ALLURE_HOME}"
                echo "[ENV] ALLURE_BIN=${env.ALLURE_BIN}"
            }
            
            // Final verification with multiple fallback methods
            sh """#!/bin/bash
                echo "[ALLURE] Final verification..."
                
                # Method 1: Try allure command from PATH
                if command -v allure >/dev/null 2>&1; then
                    echo "[ALLURE] Method 1: Found allure in PATH"
                    allure --version
                    echo "[OK] Allure CLI is ready for use via PATH"
                # Method 2: Try using ALLURE_BIN environment variable
                elif [ -n "\${ALLURE_BIN}" ] && [ -f "\${ALLURE_BIN}" ]; then
                    echo "[ALLURE] Method 2: Using ALLURE_BIN environment variable"
                    "\${ALLURE_BIN}" --version
                    echo "[OK] Allure CLI available via ALLURE_BIN: \${ALLURE_BIN}"
                # Method 3: Try direct path
                elif [ -f "${installDir}/allure-${allureVersion}/bin/allure" ]; then
                    echo "[ALLURE] Method 3: Using direct path"
                    "${installDir}/allure-${allureVersion}/bin/allure" --version
                    echo "[OK] Allure CLI available at ${installDir}/allure-${allureVersion}/bin/allure"
                else
                    echo "[ERROR] Allure CLI not found after installation"
                    echo "[DEBUG] Contents of ${installDir}:"
                    ls -la "${installDir}" || echo "Directory does not exist"
                    echo "[DEBUG] Environment variables:"
                    echo "ALLURE_HOME=\${ALLURE_HOME}"
                    echo "ALLURE_BIN=\${ALLURE_BIN}"
                    echo "PATH=\${PATH}"
                    exit 1
                fi
            """
            
            echo "[OK] Allure CLI setup completed"
            echo "[ENV] ALLURE_HOME=${env.ALLURE_HOME}"
            echo "[ENV] ALLURE_BIN=${env.ALLURE_BIN}"
            
        } catch (Exception e) {
            echo "[WARN] Could not setup Allure CLI: ${e.message}"
            echo "[FALLBACK] Pipeline will continue without Allure CLI"
            
            // Set fallback environment variables
            env.ALLURE_HOME = ""
            env.ALLURE_BIN = ""
        }
    }
}

return this