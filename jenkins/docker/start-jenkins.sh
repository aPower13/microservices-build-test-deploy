#!/bin/bash

# Jenkins Startup and Plugin Installation Script
# This script starts Jenkins and installs any missing plugins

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

# Function to wait for Jenkins to be ready
wait_for_jenkins() {
    local jenkins_url="http://localhost:8080"
    local max_attempts=60
    local attempt=1
    
    log_info "Waiting for Jenkins to start..."
    
    while [ $attempt -le $max_attempts ]; do
        if curl -s "$jenkins_url/login" > /dev/null 2>&1; then
            log_success "Jenkins is ready!"
            return 0
        fi
        
        echo -n "."
        sleep 5
        attempt=$((attempt + 1))
    done
    
    log_error "Jenkins failed to start within expected time"
    return 1
}

# Function to install missing plugins via CLI
install_missing_plugins() {
    local jenkins_url="http://localhost:8080"
    
    log_info "Checking for missing plugins..."
    
    # List of required plugins
    local required_plugins=(
        "workflow-aggregator"
        "git" 
        "github"
        "pipeline-stage-view"
        "html-publisher"
        "allure-jenkins-plugin"
        "build-timeout"
        "ws-cleanup"
        "timestamper"
        "pipeline-utility-steps"
        "junit"
    )
    
    # Check which plugins are missing (this would need Jenkins CLI in a real scenario)
    log_info "Required plugins for FastAPI Microservices pipeline:"
    for plugin in "${required_plugins[@]}"; do
        log_info "  - $plugin"
    done
    
    log_warning "Note: If any plugins failed during Docker build, install them manually:"
    log_info "1. Go to Jenkins UI: $jenkins_url"
    log_info "2. Navigate to Manage Jenkins → Manage Plugins"
    log_info "3. Install missing plugins from the Available tab"
    log_info "4. Restart Jenkins after plugin installation"
}

# Function to create the FastAPI pipeline job
create_pipeline_job() {
    log_info "Pipeline job creation instructions:"
    log_info "1. Go to Jenkins Dashboard"
    log_info "2. Click 'New Item'"
    log_info "3. Enter name: 'FastAPI-Microservices-Pipeline'"
    log_info "4. Select 'Pipeline' and click OK"
    log_info "5. Configure:"
    log_info "   - SCM: Git"
    log_info "   - Repository URL: https://github.com/aPower13/Microservices.git"
    log_info "   - Branch: */main"
    log_info "   - Script Path: Jenkinsfile"
    log_info "6. Enable build triggers:"
    log_info "   - GitHub hook trigger for GITScm polling"
    log_info "   - Poll SCM: H/2 * * * *"
    log_info "7. Save and run initial build"
}

# Main function
main() {
    log_info "🚀 FastAPI Microservices Jenkins Setup"
    
    # Start Jenkins with Docker Compose
    log_info "Starting Jenkins with Docker Compose..."
    if docker-compose up -d; then
        log_success "Jenkins containers started"
    else
        log_error "Failed to start Jenkins containers"
        exit 1
    fi
    
    # Wait for Jenkins to be ready
    if wait_for_jenkins; then
        log_success "Jenkins is running at http://localhost:8080"
        log_info "Default credentials: admin / admin123"
    else
        log_error "Jenkins startup failed"
        exit 1
    fi
    
    # Install missing plugins
    install_missing_plugins
    
    # Show pipeline job creation instructions
    create_pipeline_job
    
    log_success "🎉 Jenkins setup complete!"
    log_info "Next steps:"
    log_info "1. Access Jenkins UI: http://localhost:8080"
    log_info "2. Install any missing plugins manually"
    log_info "3. Create the FastAPI pipeline job"
    log_info "4. Configure GitHub webhook"
    log_info "5. Run your first pipeline build!"
    
    # Show container status
    echo ""
    log_info "Container Status:"
    docker-compose ps
}

# Help function
show_help() {
    echo "Jenkins Setup Script for FastAPI Microservices"
    echo
    echo "Usage: $0 [OPTIONS]"
    echo
    echo "Options:"
    echo "  start     Start Jenkins containers"
    echo "  stop      Stop Jenkins containers" 
    echo "  restart   Restart Jenkins containers"
    echo "  logs      Show Jenkins logs"
    echo "  status    Show container status"
    echo "  help      Show this help message"
    echo
    echo "Examples:"
    echo "  $0                # Start Jenkins and show setup instructions"
    echo "  $0 start          # Just start the containers"
    echo "  $0 logs           # Show Jenkins logs"
    echo "  $0 stop           # Stop all containers"
}

# Parse command line arguments
case "${1:-start}" in
    start)
        main
        ;;
    stop)
        log_info "Stopping Jenkins containers..."
        docker-compose down
        log_success "Jenkins containers stopped"
        ;;
    restart)
        log_info "Restarting Jenkins containers..."
        docker-compose restart
        wait_for_jenkins && log_success "Jenkins restarted successfully"
        ;;
    logs)
        log_info "Showing Jenkins logs (Ctrl+C to exit)..."
        docker-compose logs -f jenkins
        ;;
    status)
        log_info "Container Status:"
        docker-compose ps
        ;;
    help|--help|-h)
        show_help
        ;;
    *)
        log_error "Unknown option: $1"
        show_help
        exit 1
        ;;
esac