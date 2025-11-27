FROM jenkins/jenkins:2.462.3-lts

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

# Install core Jenkins plugins (essential for pipeline functionality)
RUN jenkins-plugin-cli --plugins \
    workflow-aggregator \
    git \
    github \
    pipeline-stage-view \
    build-timeout \
    timestamper

# Install additional plugins (with error handling for compatibility)
RUN jenkins-plugin-cli --plugins \
    html-publisher \
    ws-cleanup \
    pipeline-utility-steps \
    junit \
    || echo "Some optional plugins may not be compatible, continuing with core functionality"

# Try to install Allure plugin (optional - can be installed manually later)
RUN jenkins-plugin-cli --plugins allure-jenkins-plugin || \
    echo "Allure plugin installation failed - can be installed manually from Jenkins UI"

# Copy custom configuration (create directory first)
RUN mkdir -p /var/jenkins_home/casc_configs
COPY --chown=jenkins:jenkins jenkins.yaml /var/jenkins_home/casc_configs/jenkins.yaml

# Set Java options for better performance
ENV JAVA_OPTS="-Djenkins.install.runSetupWizard=false -Xmx2g -XX:+UseG1GC"
ENV JENKINS_OPTS="--httpPort=8080"

# Expose Jenkins ports
EXPOSE 8080 50000

# Add health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=5m --retries=3 \
  CMD curl -f http://localhost:8080/login || exit 1
