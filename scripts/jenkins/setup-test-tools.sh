#!/bin/bash
#
# Jenkins Pipeline - Setup Test Tools Script
# Sets up Allure CLI and other testing tools
#

set -e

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

# Configuration
ALLURE_VERSION="${ALLURE_VERSION:-2.24.0}"
INSTALL_DIR="${WORKSPACE:-$(pwd)}/jenkins-tools"
ALLURE_DOWNLOAD_URL="https://github.com/allure-framework/allure2/releases/download"

# Main function
main() {
    log_info "Setting up test tools and reporting..."
    
    # Create installation directory
    create_install_directory
    
    # Setup Allure CLI
    setup_allure_cli
    
    # Verify installations
    verify_installations
    
    # Export environment variables
    export_environment_variables
    
    log_success "Test tools setup completed successfully"
}

# Function to create installation directory
create_install_directory() {
    log_info "Creating installation directory: $INSTALL_DIR"
    
    if ! mkdir -p "$INSTALL_DIR"; then
        log_error "Failed to create installation directory: $INSTALL_DIR"
        exit 1
    fi
    
    log_success "Installation directory created: $INSTALL_DIR"
}

# Function to setup Allure CLI
setup_allure_cli() {
    local allure_bin="$INSTALL_DIR/allure-$ALLURE_VERSION/bin/allure"
    
    log_info "Setting up Allure CLI version $ALLURE_VERSION..."
    
    # Check if Allure is already installed
    if [ -f "$allure_bin" ]; then
        log_info "Allure CLI already installed at $allure_bin"
        
        # Verify existing installation
        if "$allure_bin" --version >/dev/null 2>&1; then
            log_success "Existing Allure CLI installation is working"
            return 0
        else
            log_warn "Existing Allure CLI installation is corrupted, reinstalling..."
            rm -rf "$INSTALL_DIR/allure-$ALLURE_VERSION"
        fi
    fi
    
    # Install Allure CLI
    install_allure_cli
}

# Function to install Allure CLI
install_allure_cli() {
    log_info "Installing Allure CLI $ALLURE_VERSION..."
    
    local temp_dir
    temp_dir=$(mktemp -d)
    
    # Ensure cleanup of temp directory
    trap "rm -rf '$temp_dir'" EXIT
    
    (
        cd "$temp_dir"
        
        # Download Allure
        local download_url="$ALLURE_DOWNLOAD_URL/$ALLURE_VERSION/allure-$ALLURE_VERSION.tgz"
        log_info "Downloading Allure from: $download_url"
        
        if ! curl -L -f -o allure.tgz "$download_url"; then
            log_error "Failed to download Allure CLI from $download_url"
            exit 1
        fi
        
        # Verify download
        if [ ! -s allure.tgz ]; then
            log_error "Downloaded file is empty or corrupted"
            exit 1
        fi
        
        log_success "Allure CLI downloaded successfully"
        
        # Extract Allure to installation directory
        log_info "Extracting Allure CLI to $INSTALL_DIR..."
        
        if ! tar -xzf allure.tgz -C "$INSTALL_DIR"; then
            log_error "Failed to extract Allure CLI"
            exit 1
        fi
        
        log_success "Allure CLI extracted successfully"
    )
    
    # Make Allure executable
    local allure_bin="$INSTALL_DIR/allure-$ALLURE_VERSION/bin/allure"
    chmod +x "$allure_bin"
    
    # Verify installation
    if "$allure_bin" --version >/dev/null 2>&1; then
        log_success "Allure CLI $ALLURE_VERSION installed successfully"
    else
        log_error "Allure CLI installation verification failed"
        exit 1
    fi
}

# Function to verify installations
verify_installations() {
    log_info "Verifying test tool installations..."
    
    local allure_bin="$INSTALL_DIR/allure-$ALLURE_VERSION/bin/allure"
    
    # Verify Allure CLI
    if [ -f "$allure_bin" ]; then
        log_info "Verifying Allure CLI..."
        
        local allure_version
        allure_version=$("$allure_bin" --version 2>/dev/null || echo "unknown")
        
        if [[ "$allure_version" == *"$ALLURE_VERSION"* ]]; then
            log_success "Allure CLI verified: $allure_version"
        else
            log_warn "Allure CLI version mismatch. Expected: $ALLURE_VERSION, Got: $allure_version"
        fi
        
        # Check Allure binary permissions
        if [ -x "$allure_bin" ]; then
            log_success "Allure CLI is executable"
        else
            log_error "Allure CLI is not executable"
            exit 1
        fi
    else
        log_error "Allure CLI binary not found at expected location: $allure_bin"
        exit 1
    fi
    
    # Verify system tools
    verify_system_tools
}

# Function to verify system tools
verify_system_tools() {
    log_info "Verifying system tools availability..."
    
    local required_tools=(
        "curl"
        "tar"
        "java"
    )
    
    local missing_tools=()
    
    for tool in "${required_tools[@]}"; do
        if command -v "$tool" >/dev/null 2>&1; then
            log_success "$tool is available"
        else
            log_warn "$tool is not available"
            missing_tools+=("$tool")
        fi
    done
    
    if [ ${#missing_tools[@]} -gt 0 ]; then
        log_warn "Missing system tools: ${missing_tools[*]}"
        
        # Java is critical for Allure
        if [[ " ${missing_tools[*]} " == *" java "* ]]; then
            log_error "Java is required for Allure CLI but not available"
            log_info "Please ensure Java is installed and in PATH"
            exit 1
        fi
    else
        log_success "All required system tools are available"
    fi
}

# Function to export environment variables
export_environment_variables() {
    local allure_bin="$INSTALL_DIR/allure-$ALLURE_VERSION/bin/allure"
    local allure_home="$INSTALL_DIR/allure-$ALLURE_VERSION"
    
    log_info "Exporting environment variables..."
    
    # Export for current session
    export ALLURE_BIN="$allure_bin"
    export ALLURE_HOME="$allure_home"
    
    # Create environment file for Jenkins
    local env_file="$INSTALL_DIR/allure-env.sh"
    cat > "$env_file" << EOF
#!/bin/bash
# Allure CLI environment variables
export ALLURE_BIN="$allure_bin"
export ALLURE_HOME="$allure_home"
export PATH="\$ALLURE_HOME/bin:\$PATH"
EOF
    
    chmod +x "$env_file"
    
    log_success "Environment variables exported:"
    log_info "  ALLURE_BIN=$ALLURE_BIN"
    log_info "  ALLURE_HOME=$ALLURE_HOME"
    log_info "  Environment file: $env_file"
}

# Function to handle setup failures
handle_setup_failure() {
    log_error "Test tools setup failed: $1"
    log_info "Pipeline will continue with basic reporting"
    
    # Set fallback environment variables
    export ALLURE_HOME=""
    export ALLURE_BIN=""
    
    # Create empty environment file
    local env_file="$INSTALL_DIR/allure-env.sh"
    mkdir -p "$(dirname "$env_file")"
    cat > "$env_file" << EOF
#!/bin/bash
# Allure CLI not available - fallback environment
export ALLURE_BIN=""
export ALLURE_HOME=""
EOF
    
    log_warn "Fallback environment configured"
}

# Function to display usage information
usage() {
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Jenkins Pipeline - Setup Test Tools Script"
    echo "Sets up Allure CLI and other testing tools"
    echo ""
    echo "Options:"
    echo "  -h, --help              Show this help message"
    echo "  --allure-version VER    Set Allure version (default: $ALLURE_VERSION)"
    echo "  --install-dir DIR       Set installation directory (default: $INSTALL_DIR)"
    echo "  --force-reinstall       Force reinstallation even if tools exist"
    echo ""
    echo "Environment variables:"
    echo "  WORKSPACE              Jenkins workspace directory"
    echo "  ALLURE_VERSION         Allure CLI version to install"
    echo ""
    echo "Requirements:"
    echo "  - curl (for downloading)"
    echo "  - tar (for extraction)"
    echo "  - java (for Allure CLI)"
    echo ""
}

# Handle command line arguments
FORCE_REINSTALL=false

while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help)
            usage
            exit 0
            ;;
        --allure-version)
            ALLURE_VERSION="$2"
            shift 2
            ;;
        --install-dir)
            INSTALL_DIR="$2"
            shift 2
            ;;
        --force-reinstall)
            FORCE_REINSTALL=true
            shift
            ;;
        *)
            log_error "Unknown option: $1"
            usage
            exit 1
            ;;
    esac
done

# Handle force reinstall
if [ "$FORCE_REINSTALL" = true ]; then
    log_info "Force reinstall requested, removing existing installations..."
    rm -rf "$INSTALL_DIR/allure-$ALLURE_VERSION"
fi

# Execute main function with error handling
if ! main; then
    handle_setup_failure "Main setup function failed"
    exit 1
fi