#!/bin/bash

# Jenkins Installation Script - Multiple Options
# This script provides different ways to install and configure Jenkins

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

log_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

log_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

log_error() {
    echo -e "${RED}❌ $1${NC}"
}

log_section() {
    echo -e "\n${BLUE}=== $1 ===${NC}"
}

# Check system requirements
check_system() {
    log_section "System Requirements Check"
    
    # Check Java
    if command -v java >/dev/null 2>&1; then
        local java_version=$(java -version 2>&1 | head -n1 | cut -d'"' -f2)
        log_success "Java found: $java_version"
    else
        log_error "Java not found - Jenkins requires Java 11 or higher"
        return 1
    fi
    
    # Check curl
    if command -v curl >/dev/null 2>&1; then
        log_success "curl found"
    else
        log_warning "curl not found - may be needed for downloads"
    fi
    
    # Check system type
    local os_type=$(uname -s)
    log_info "Operating System: $os_type"
    
    case "$os_type" in
        "Darwin")
            log_info "macOS detected - will use Homebrew installation method"
            ;;
        "Linux")
            log_info "Linux detected - will use package manager installation"
            ;;
        *)
            log_warning "Unknown OS - manual installation may be required"
            ;;
    esac
}

# Install Jenkins on macOS
install_jenkins_macos() {
    log_section "Installing Jenkins on macOS"
    
    # Check if Homebrew is installed
    if ! command -v brew >/dev/null 2>&1; then
        log_error "Homebrew not found. Please install Homebrew first:"
        log_info "  /bin/bash -c \"\$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)\""
        return 1
    fi
    
    log_info "Installing Jenkins via Homebrew..."
    
    # Install Jenkins LTS
    brew install jenkins-lts
    
    # Start Jenkins service
    brew services start jenkins-lts
    
    log_success "Jenkins installed and started via Homebrew"
    log_info "Jenkins will be available at: http://localhost:8080"
    log_info "To stop Jenkins: brew services stop jenkins-lts"
    log_info "To restart Jenkins: brew services restart jenkins-lts"
    
    # Show initial password location
    local jenkins_home="$(brew --prefix)/var/lib/jenkins"
    log_info "Initial admin password location: $jenkins_home/secrets/initialAdminPassword"
}

# Install Jenkins on Linux
install_jenkins_linux() {
    log_section "Installing Jenkins on Linux"
    
    # Detect Linux distribution
    if [ -f /etc/os-release ]; then
        . /etc/os-release
        local distro=$ID
    else
        log_error "Cannot detect Linux distribution"
        return 1
    fi
    
    case "$distro" in
        "ubuntu"|"debian")
            install_jenkins_ubuntu
            ;;
        "centos"|"rhel"|"fedora")
            install_jenkins_rhel
            ;;
        *)
            log_warning "Unsupported Linux distribution: $distro"
            show_manual_installation
            ;;
    esac
}

# Install Jenkins on Ubuntu/Debian
install_jenkins_ubuntu() {
    log_info "Installing Jenkins on Ubuntu/Debian..."
    
    # Update package list
    sudo apt-get update
    
    # Install Java if not present
    if ! command -v java >/dev/null 2>&1; then
        log_info "Installing OpenJDK 11..."
        sudo apt-get install -y openjdk-11-jdk
    fi
    
    # Add Jenkins repository key
    curl -fsSL https://pkg.jenkins.io/debian-stable/jenkins.io-2023.key | sudo tee \
        /usr/share/keyrings/jenkins-keyring.asc > /dev/null
    
    # Add Jenkins repository
    echo deb [signed-by=/usr/share/keyrings/jenkins-keyring.asc] \
        https://pkg.jenkins.io/debian-stable binary/ | sudo tee \
        /etc/apt/sources.list.d/jenkins.list > /dev/null
    
    # Update package list and install Jenkins
    sudo apt-get update
    sudo apt-get install -y jenkins
    
    # Start and enable Jenkins service
    sudo systemctl start jenkins
    sudo systemctl enable jenkins
    
    log_success "Jenkins installed and started on Ubuntu/Debian"
    log_info "Jenkins is available at: http://localhost:8080"
    log_info "Initial admin password: sudo cat /var/lib/jenkins/secrets/initialAdminPassword"
}

# Install Jenkins on RHEL/CentOS/Fedora
install_jenkins_rhel() {
    log_info "Installing Jenkins on RHEL/CentOS/Fedora..."
    
    # Install Java if not present
    if ! command -v java >/dev/null 2>&1; then
        log_info "Installing OpenJDK 11..."
        sudo yum install -y java-11-openjdk-devel
    fi
    
    # Add Jenkins repository
    sudo wget -O /etc/yum.repos.d/jenkins.repo https://pkg.jenkins.io/redhat-stable/jenkins.repo
    sudo rpm --import https://pkg.jenkins.io/redhat-stable/jenkins.io-2023.key
    
    # Install Jenkins
    sudo yum install -y jenkins
    
    # Start and enable Jenkins service
    sudo systemctl start jenkins
    sudo systemctl enable jenkins
    
    log_success "Jenkins installed and started on RHEL/CentOS/Fedora"
    log_info "Jenkins is available at: http://localhost:8080"
    log_info "Initial admin password: sudo cat /var/lib/jenkins/secrets/initialAdminPassword"
}

# Show manual installation instructions
show_manual_installation() {
    log_section "Manual Jenkins Installation"
    
    echo "For manual installation, follow these steps:"
    echo
    echo "1. 📋 Download Jenkins WAR file:"
    echo "   curl -O https://get.jenkins.io/war-stable/2.462.3/jenkins.war"
    echo
    echo "2. 🚀 Start Jenkins:"
    echo "   java -jar jenkins.war --httpPort=8080"
    echo
    echo "3. 🌐 Access Jenkins:"
    echo "   http://localhost:8080"
    echo
    echo "4. 🔑 Get initial password:"
    echo "   Check console output or ~/.jenkins/secrets/initialAdminPassword"
    echo
    echo "5. 🔌 Install required plugins:"
    echo "   - Pipeline plugins (workflow-aggregator)"
    echo "   - Git plugin"
    echo "   - GitHub plugin"
    echo "   - HTML Publisher plugin"
    echo "   - Build Timeout plugin"
    echo "   - Workspace Cleanup plugin"
    echo
    log_info "See jenkins/README.md for complete setup instructions"
}

# Configure Jenkins for FastAPI project
configure_jenkins() {
    log_section "Jenkins Configuration for FastAPI Microservices"
    
    echo "After Jenkins is running, complete the setup:"
    echo
    echo "1. 🔓 Initial Setup:"
    echo "   - Access http://localhost:8080"
    echo "   - Enter initial admin password"
    echo "   - Install suggested plugins + required plugins"
    echo "   - Create admin user"
    echo
    echo "2. 🔌 Required Plugins:"
    echo "   - Pipeline (workflow-aggregator)"
    echo "   - Git"
    echo "   - GitHub"
    echo "   - HTML Publisher"
    echo "   - Allure (optional)"
    echo "   - Build Timeout"
    echo "   - Workspace Cleanup"
    echo
    echo "3. 🛠️ Create Pipeline Job:"
    echo "   - New Item → Pipeline"
    echo "   - Name: FastAPI-Microservices-Pipeline"
    echo "   - SCM: Git"
    echo "   - Repository: https://github.com/aPower13/Microservices.git"
    echo "   - Branch: */main"
    echo "   - Script Path: Jenkinsfile"
    echo
    echo "4. 🔗 Configure GitHub Webhook:"
    echo "   - GitHub repo → Settings → Webhooks"
    echo "   - Payload URL: http://your-server:8080/github-webhook/"
    echo "   - Content type: application/json"
    echo "   - Events: Push events"
    echo
    log_success "Jenkins will be ready for FastAPI microservices CI/CD!"
}

# Show Docker alternative
show_docker_info() {
    log_section "Docker Installation Option"
    
    echo "If you prefer Docker (requires Docker to be installed):"
    echo
    echo "1. 🐳 Install Docker:"
    echo "   - macOS: brew install docker"
    echo "   - Ubuntu: sudo apt-get install docker.io docker-compose"
    echo
    echo "2. 🚀 Start Jenkins with Docker:"
    echo "   cd jenkins/docker"
    echo "   docker-compose up -d"
    echo
    echo "3. 🌐 Access Jenkins:"
    echo "   http://localhost:8080"
    echo "   Credentials: admin / admin123"
    echo
    log_info "Docker setup provides pre-configured Jenkins with all plugins"
}

# Main installation function
main() {
    local install_method="${1:-auto}"
    
    log_section "FastAPI Microservices Jenkins Setup"
    
    # Check system requirements
    if ! check_system; then
        log_error "System requirements not met"
        exit 1
    fi
    
    case "$install_method" in
        "auto")
            # Auto-detect and install
            local os_type=$(uname -s)
            case "$os_type" in
                "Darwin")
                    install_jenkins_macos
                    ;;
                "Linux")
                    install_jenkins_linux
                    ;;
                *)
                    show_manual_installation
                    ;;
            esac
            ;;
        "macos"|"homebrew")
            install_jenkins_macos
            ;;
        "linux"|"ubuntu"|"debian")
            install_jenkins_ubuntu
            ;;
        "rhel"|"centos"|"fedora")
            install_jenkins_rhel
            ;;
        "manual")
            show_manual_installation
            ;;
        "docker")
            show_docker_info
            ;;
        *)
            log_error "Unknown installation method: $install_method"
            show_help
            exit 1
            ;;
    esac
    
    # Show configuration steps
    configure_jenkins
    
    log_success "🎉 Jenkins installation complete!"
}

# Help function
show_help() {
    echo "Jenkins Installation Script for FastAPI Microservices"
    echo
    echo "Usage: $0 [METHOD]"
    echo
    echo "Installation Methods:"
    echo "  auto       Auto-detect OS and install (default)"
    echo "  macos      Install via Homebrew on macOS"
    echo "  linux      Install on Linux (auto-detect distribution)"
    echo "  ubuntu     Install on Ubuntu/Debian"
    echo "  rhel       Install on RHEL/CentOS/Fedora"
    echo "  manual     Show manual installation instructions"
    echo "  docker     Show Docker installation option"
    echo "  help       Show this help message"
    echo
    echo "Examples:"
    echo "  $0              # Auto-detect and install"
    echo "  $0 macos        # Install on macOS with Homebrew"
    echo "  $0 manual       # Show manual installation steps"
    echo "  $0 docker       # Show Docker setup instructions"
}

# Parse command line arguments
case "${1:-auto}" in
    help|--help|-h)
        show_help
        ;;
    *)
        main "$@"
        ;;
esac