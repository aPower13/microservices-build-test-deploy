#!/usr/bin/env groovy

/**
 * Setup Python Environment and Dependencies
 */
def call(Map config = [:]) {
    echo "[PYTHON] Setting up Python environment and dependencies"
    
    sh '''
        # Create Python virtual environment
        python3 -m venv "${PYTHON_ENV}"
        
        # Activate virtual environment and install dependencies
        . "${PYTHON_ENV}/bin/activate"
        
        # Upgrade pip and setuptools
        pip install --upgrade pip setuptools wheel
        
        # Install dependencies from requirements.txt
        if [ -f "requirements.txt" ]; then
            echo "[INSTALL] Installing dependencies from requirements.txt..."
            pip install -r requirements.txt
            echo "[OK] Requirements installation completed"
        else
            echo "[WARN] requirements.txt not found, installing dependencies manually..."
            pip install fastapi uvicorn sqlalchemy "pydantic[email]" pytest httpx pytest-asyncio pytest-cov==6.0.0 pytest-html pytest-json-report pytest-junit-xml bzt allure-pytest pandas email-validator
            echo "[OK] Manual dependency installation completed"
        fi
        
        # Verify critical dependencies
        echo "[DEBUG] Verifying critical dependencies..."
        python -c "import fastapi; print('FastAPI: ' + fastapi.__version__)" || echo "[ERROR] FastAPI import failed"
        python -c "import pydantic; print('Pydantic: ' + pydantic.__version__)" || echo "[ERROR] Pydantic import failed"
        python -c "import pytest; print('Pytest: ' + pytest.__version__)" || echo "[ERROR] Pytest import failed"
        python -c "import httpx; print('HTTPX: ' + httpx.__version__)" || echo "[ERROR] HTTPX import failed"
        python -c "import email_validator; print('Email validator: OK')" || echo "[WARN] Email validator check failed"
        
        # Show installed packages for debugging
        echo "[INFO] Installed packages:"
        pip list | grep -E "(fastapi|pydantic|pytest|httpx|allure|coverage|junit)"
    '''
    
    // Create test reports directory
    sh '''
        mkdir -p test-reports
        mkdir -p allure-results
        touch test-reports/.gitkeep
        touch allure-results/.gitkeep
    '''
}

return this