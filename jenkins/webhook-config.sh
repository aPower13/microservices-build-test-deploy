#!/bin/bash

# GitHub Webhook Configuration Script for Jenkins Integration
# This script helps configure GitHub webhooks for automatic pipeline triggering

set -euo pipefail

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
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

# Function to display webhook configuration instructions
show_webhook_config() {
    local jenkins_url="$1"
    
    log_section "GitHub Webhook Configuration"
    
    echo "To configure GitHub webhooks for automatic pipeline triggering:"
    echo
    echo "1. 🌐 Go to your GitHub repository:"
    echo "   https://github.com/aPower13/Microservices"
    echo
    echo "2. ⚙️  Navigate to Settings → Webhooks"
    echo
    echo "3. 🆕 Click 'Add webhook'"
    echo
    echo "4. 📝 Configure the webhook:"
    echo "   • Payload URL: ${jenkins_url}/github-webhook/"
    echo "   • Content type: application/json"
    echo "   • Secret: (optional, for security)"
    echo "   • Events: 'Just the push event' or 'Send me everything'"
    echo "   • Active: ✅ Checked"
    echo
    echo "5. 💾 Click 'Add webhook'"
    echo
    log_success "Webhook will trigger Jenkins builds on Git commits!"
}

# Function to generate Jenkins job configuration
generate_jenkins_job_config() {
    local output_file="$1"
    
    log_section "Generating Jenkins Job Configuration"
    
    cat > "$output_file" << 'EOF'
<?xml version='1.1' encoding='UTF-8'?>
<flow-definition plugin="workflow-job@2.42">
  <actions/>
  <description>FastAPI Microservices CI/CD Pipeline with Quality Gates&#xd;
&#xd;
This pipeline runs comprehensive API tests and baseline load tests with strict quality gates for every Git commit.&#xd;
&#xd;
Quality Gates:&#xd;
- API Tests: 100% pass rate required&#xd;
- Load Tests: &lt;2s response time, &gt;50 req/s throughput, &lt;1% error rate&#xd;
&#xd;
Reports Generated:&#xd;
- HTML Test Reports (interactive)&#xd;
- JSON Test Results (CI/CD integration)&#xd;
- Allure Reports (advanced analytics)&#xd;
- Load Test Performance Metrics</description>
  <keepDependencies>false</keepDependencies>
  <properties>
    <hudson.plugins.jira.JiraProjectProperty plugin="jira@3.7"/>
    <org.jenkinsci.plugins.workflow.job.properties.PipelineTriggersJobProperty>
      <triggers>
        <hudson.triggers.SCMTrigger>
          <spec>H/2 * * * *</spec>
          <ignorePostCommitHooks>false</ignorePostCommitHooks>
        </hudson.triggers.SCMTrigger>
        <com.cloudbees.jenkins.GitHubPushTrigger plugin="github@1.34.1">
          <spec></spec>
        </com.cloudbees.jenkins.GitHubPushTrigger>
      </triggers>
    </org.jenkinsci.plugins.workflow.job.properties.PipelineTriggersJobProperty>
    <org.jenkinsci.plugins.workflow.job.properties.DisableConcurrentBuildsJobProperty/>
  </properties>
  <definition class="org.jenkinsci.plugins.workflow.cps.CpsScmFlowDefinition" plugin="workflow-cps@2.92">
    <scm class="hudson.plugins.git.GitSCM" plugin="git@4.8.3">
      <configVersion>2</configVersion>
      <userRemoteConfigs>
        <hudson.plugins.git.UserRemoteConfig>
          <url>https://github.com/aPower13/Microservices.git</url>
        </hudson.plugins.git.UserRemoteConfig>
      </userRemoteConfigs>
      <branches>
        <hudson.plugins.git.BranchSpec>
          <name>*/main</name>
        </hudson.plugins.git.BranchSpec>
      </branches>
      <doGenerateSubmoduleConfigurations>false</doGenerateSubmoduleConfigurations>
      <submoduleCfg class="empty-list"/>
      <extensions/>
    </scm>
    <scriptPath>Jenkinsfile</scriptPath>
    <lightweight>true</lightweight>
  </definition>
  <triggers/>
  <disabled>false</disabled>
</flow-definition>
EOF

    log_success "Jenkins job configuration generated: $output_file"
    log_info "Import this configuration when creating your Jenkins pipeline job"
}

# Function to create Docker setup for Jenkins
create_jenkins_docker_setup() {
    local output_dir="$1"
    
    log_section "Creating Jenkins Docker Setup"
    
    mkdir -p "$output_dir"
    
    # Create Dockerfile for Jenkins with required plugins
    cat > "$output_dir/Dockerfile" << 'EOF'
FROM jenkins/jenkins:2.414.1-lts

# Install additional plugins
USER root

# Install system dependencies
RUN apt-get update && apt-get install -y \
    python3 \
    python3-pip \
    python3-venv \
    curl \
    wget \
    jq \
    bc \
    && rm -rf /var/lib/apt/lists/*

# Switch back to Jenkins user
USER jenkins

# Install Jenkins plugins
RUN jenkins-plugin-cli --plugins \
    workflow-aggregator \
    git \
    github \
    pipeline-stage-view \
    html-publisher \
    allure-jenkins-plugin \
    build-timeout \
    ws-cleanup \
    timestamper \
    pipeline-utility-steps \
    json-path-api

# Copy custom configuration
COPY --chown=jenkins:jenkins jenkins.yaml /var/jenkins_home/casc_configs/jenkins.yaml

# Set Java options
ENV JAVA_OPTS="-Djenkins.install.runSetupWizard=false"
EOF

    # Create docker-compose.yml
    cat > "$output_dir/docker-compose.yml" << 'EOF'
version: '3.8'

services:
  jenkins:
    build: .
    container_name: fastapi-jenkins
    ports:
      - "8080:8080"
      - "50000:50000"
    volumes:
      - jenkins_home:/var/jenkins_home
      - /var/run/docker.sock:/var/run/docker.sock
    environment:
      - JENKINS_OPTS=--httpPort=8080
      - JAVA_OPTS=-Djenkins.install.runSetupWizard=false
    restart: unless-stopped
    networks:
      - jenkins-network

volumes:
  jenkins_home:

networks:
  jenkins-network:
    driver: bridge
EOF

    # Create Jenkins configuration as code
    cat > "$output_dir/jenkins.yaml" << 'EOF'
jenkins:
  systemMessage: "FastAPI Microservices Jenkins Server\n\nConfigured with CI/CD pipelines for automated testing and quality gates."
  
  globalNodeProperties:
    - envVars:
        env:
          - key: "PYTHONPATH"
            value: "/var/jenkins_home/workspace"
          - key: "JAVA_OPTS"
            value: "-Xmx2g -XX:+UseG1GC"

  securityRealm:
    local:
      allowsSignup: false
      users:
        - id: "admin"
          password: "admin123"
          
  authorizationStrategy:
    loggedInUsersCanDoAnything:
      allowAnonymousRead: false

tool:
  git:
    installations:
      - name: "Default"
        home: "/usr/bin/git"

unclassified:
  location:
    adminAddress: "admin@fastapi-microservices.local"
    url: "http://localhost:8080/"
    
  timestamper:
    allPipelines: true
    
  htmlPublisher:
    disableWrapperDisplay: false
EOF

    log_success "Jenkins Docker setup created in: $output_dir"
    log_info "To start Jenkins:"
    log_info "  cd $output_dir"
    log_info "  docker-compose up -d"
    log_info "  Access Jenkins at: http://localhost:8080"
    log_info "  Default credentials: admin / admin123"
}

# Function to display setup summary
show_setup_summary() {
    log_section "Jenkins Pipeline Setup Summary"
    
    echo "📋 Files Created:"
    echo "   • Jenkinsfile - Main pipeline configuration"
    echo "   • jenkins/README.md - Comprehensive documentation"  
    echo "   • jenkins/quality-gate-validator.sh - Quality gate validation script"
    echo "   • jenkins/webhook-config.sh - This configuration script"
    echo "   • jenkins/jenkins-job-config.xml - Job configuration template"
    echo "   • jenkins/docker/ - Docker setup for Jenkins server"
    echo
    echo "🚀 Next Steps:"
    echo "   1. Set up Jenkins server (use Docker setup or existing installation)"
    echo "   2. Install required Jenkins plugins (see documentation)"
    echo "   3. Create pipeline job using provided configuration"
    echo "   4. Configure GitHub webhook for automatic triggering"
    echo "   5. Run initial pipeline build to validate setup"
    echo
    echo "📊 Quality Gates Configured:"
    echo "   • API Tests: 100% pass rate required"
    echo "   • Load Tests: <2s response, >50 req/s, <1% errors"
    echo "   • Automatic commit approval/rejection"
    echo "   • Comprehensive reporting (HTML, JSON, Allure)"
    echo
    log_success "Jenkins CI/CD pipeline is ready for deployment! 🎉"
}

# Main function
main() {
    local jenkins_url="${1:-http://localhost:8080}"
    local output_dir="${SCRIPT_DIR}"
    
    log_section "FastAPI Microservices Jenkins Setup"
    
    # Generate Jenkins job configuration
    generate_jenkins_job_config "${output_dir}/jenkins-job-config.xml"
    
    # Create Docker setup
    create_jenkins_docker_setup "${output_dir}/docker"
    
    # Show webhook configuration
    show_webhook_config "$jenkins_url"
    
    # Display setup summary
    show_setup_summary
}

# Help function
show_help() {
    echo "GitHub Webhook Configuration Script for Jenkins"
    echo
    echo "Usage: $0 [JENKINS_URL]"
    echo
    echo "Arguments:"
    echo "  JENKINS_URL    Jenkins server URL (default: http://localhost:8080)"
    echo
    echo "Examples:"
    echo "  $0                                    # Use default localhost"
    echo "  $0 https://jenkins.mycompany.com     # Use custom Jenkins URL"
    echo
    echo "This script generates:"
    echo "  • Jenkins job configuration XML"
    echo "  • Docker setup for Jenkins server"
    echo "  • GitHub webhook configuration instructions"
}

# Parse command line arguments
case "${1:-}" in
    -h|--help)
        show_help
        exit 0
        ;;
    *)
        main "$@"
        ;;
esac