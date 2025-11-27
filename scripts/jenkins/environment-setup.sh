#!/bin/bash
#
# Jenkins Pipeline - Environment Setup Script
# Sets up Python virtual environment and installs dependencies
#

set -ex  # Exit on error and show commands

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
log_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[OK]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }
log_debug() { echo -e "${BLUE}[DEBUG]${NC} $1"; }

# Main function
main() {
    log_info "Setting up Python environment..."
    
    # Display environment information
    log_debug "Current working directory: $(pwd)"
    log_debug "Available disk space: $(df -h . | tail -1)"
    log_debug "Python version: $(python3 --version 2>&1 || echo 'Python3 not found')"
    log_debug "Pip version: $(python3 -m pip --version 2>&1 || echo 'Pip not available')"
    
    # Validate Python3 availability
    if ! command -v python3 >/dev/null 2>&1; then
        log_error "Python3 is not installed or not in PATH"
        exit 1
    fi
    
    # Create virtual environment if it doesn't exist
    if [ ! -d ".venv" ]; then
        log_info "Creating Python virtual environment..."
        python3 -m venv .venv
        log_success "Virtual environment created"
    else
        log_info "Virtual environment already exists"
    fi
    
    # Activate virtual environment
    log_info "Activating virtual environment..."
    source .venv/bin/activate
    
    # Verify virtual environment activation
    if [ -z "$VIRTUAL_ENV" ]; then
        log_error "Failed to activate virtual environment"
        exit 1
    fi
    log_success "Virtual environment activated: $VIRTUAL_ENV"
    
    # Upgrade pip to latest version
    log_info "Upgrading pip to latest version..."
    pip install --upgrade pip
    log_success "Pip upgraded successfully"
    
    # Install dependencies
    install_dependencies
    
    # Verify key dependencies
    verify_dependencies
    
    log_success "Python environment setup completed successfully"
}

# Function to install dependencies
install_dependencies() {
    if [ -f "requirements.txt" ]; then
        log_info "Installing dependencies from requirements.txt..."
        pip install -r requirements.txt
        log_success "Dependencies installed from requirements.txt"
    else
        log_warn "requirements.txt not found, installing basic dependencies..."
        
        # Core FastAPI dependencies
        local BASIC_DEPS=(
            "fastapi"
            "uvicorn"
            "sqlalchemy"
            "pydantic"
            "pytest"
            "locust"
            "allure-pytest"
            "pytest-html"
            "pytest-json-report"
            "pytest-cov"
        )
        
        log_info "Installing basic dependencies: ${BASIC_DEPS[*]}"
        pip install "${BASIC_DEPS[@]}"
        log_success "Basic dependencies installed"
    fi
}

# Function to verify key dependencies
verify_dependencies() {
    log_info "Verifying key dependencies installation..."
    
    local KEY_PACKAGES=(
        "fastapi"
        "uvicorn"
        "pytest"
        "locust"
        "sqlalchemy"
        "allure-pytest"
    )
    
    local MISSING_PACKAGES=()
    
    for package in "${KEY_PACKAGES[@]}"; do
        if pip list | grep -qi "^$package "; then
            log_success "$package is installed"
        else
            log_warn "$package is missing"
            MISSING_PACKAGES+=("$package")
        fi
    done
    
    if [ ${#MISSING_PACKAGES[@]} -eq 0 ]; then
        log_success "All key dependencies verified successfully"
    else
        log_warn "Missing packages: ${MISSING_PACKAGES[*]}"
        log_info "Pipeline will continue, but some features may not work properly"
    fi
    
    # Display installed packages for debugging
    log_debug "Installed Python packages:"
    pip list | head -20
    
    log_info "Python environment verification completed"
}

# Function to display usage information
usage() {
    echo "Usage: $0"
    echo ""
    echo "Jenkins Pipeline - Environment Setup Script"
    echo "Sets up Python virtual environment and installs dependencies"
    echo ""
    echo "Requirements:"
    echo "  - Python 3.x installed"
    echo "  - pip package manager"
    echo "  - Optional: requirements.txt file in current directory"
    echo ""
    echo "Environment variables:"
    echo "  - No specific environment variables required"
    echo ""
}

# Handle command line arguments
case "${1:-}" in
    -h|--help|help)
        usage
        exit 0
        ;;
    *)
        main "$@"
        ;;
esac