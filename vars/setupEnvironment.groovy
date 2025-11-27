#!/usr/bin/env groovy

/**
 * Setup Environment - Checkout code and display build information
 */
def call(Map config = [:]) {
    echo "[START] Starting FastAPI Microservices CI/CD Pipeline"
    echo "Build Number: ${env.BUILD_NUMBER}"
    echo "Git Commit: ${env.GIT_COMMIT}"
    echo "Git Branch: ${env.GIT_BRANCH}"
    echo "Build URL: ${env.BUILD_URL}"
    echo "Triggered by: ${env.BUILD_CAUSE ?: 'Unknown'}"
    
    // Enhanced duplicate build detection
    if (env.BUILD_NUMBER && env.BUILD_NUMBER.toInteger() > 1) {
        def previousBuild = currentBuild.previousBuild
        if (previousBuild) {
            echo "[STATS] Previous Build Info:"
            echo "   - Previous Build #${previousBuild.number}: ${previousBuild.result}"
            echo "   - Previous Build Time: ${new Date(previousBuild.timeInMillis)}"
            echo "   - Current Build Time: ${new Date(currentBuild.timeInMillis)}"
            
            // Check time difference
            def timeDiff = (currentBuild.timeInMillis - previousBuild.timeInMillis) / 1000 / 60 // minutes
            echo "   - Time between builds: ${timeDiff} minutes"
            
            if (timeDiff < 2) {
                echo "[WARN] RAPID BUILD DETECTED: Less than 2 minutes since last build!"
                echo "   This might indicate duplicate triggers or polling conflicts."
            }
        }
    }
    
    // Clean workspace and checkout code
    deleteDir()
    checkout scm
    
    // Display Git information
    sh '''
        echo "[INFO] Repository Information:"
        git log --oneline -1
        git status --porcelain
        
        echo "[DEBUG] Build Environment:"
        echo "Workspace: ${WORKSPACE}"
        echo "Job Name: ${JOB_NAME}"
        echo "Build ID: ${BUILD_ID}"
    '''
}

return this