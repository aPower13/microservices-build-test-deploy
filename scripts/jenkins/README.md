# Jenkins Pipeline Scripts

This directory contains modular shell scripts for the FastAPI microservice Jenkins CI/CD pipeline. Each script handles a specific stage of the pipeline, improving maintainability, reusability, and debugging capabilities.

## 📁 Scripts Overview

| Script | Purpose | Stage |
|--------|---------|-------|
| `environment-setup.sh` | Python environment setup and dependency installation | Environment Setup |
| `start-services.sh` | FastAPI service startup and health verification | Start Services |
| `setup-test-tools.sh` | Allure CLI installation and tool configuration | Setup Test Tools |
| `run-api-tests.sh` | API test execution with comprehensive reporting | API Tests |
| `run-load-tests.sh` | Load testing with Locust and pytest | Load Tests |
| `generate-allure-reports.sh` | Allure HTML report generation | Generate Allure Reports |
| `publish-allure-results.sh` | Post-build Allure results publishing and Jenkins integration | Post-build Allure Processing |
| `cleanup-resources.sh` | Resource cleanup and service shutdown | Post-build Cleanup |

## 🚀 Quick Start

All scripts are designed to be run from the project root directory:

```bash
# Environment setup
./scripts/jenkins/environment-setup.sh

# Start services
./scripts/jenkins/start-services.sh

# Setup test tools
./scripts/jenkins/setup-test-tools.sh

# Run API tests
./scripts/jenkins/run-api-tests.sh

# Run load tests
./scripts/jenkins/run-load-tests.sh

# Generate Allure reports
./scripts/jenkins/generate-allure-reports.sh

# Publish Allure results (post-build)
./scripts/jenkins/publish-allure-results.sh

# Cleanup resources
./scripts/jenkins/cleanup-resources.sh
```

## 📋 Script Details

### environment-setup.sh
**Purpose:** Sets up Python virtual environment and installs dependencies

**Features:**
- Creates and activates Python virtual environment
- Installs dependencies from requirements.txt or fallback packages
- Verifies key dependency installation
- Enhanced error handling and logging

**Usage:**
```bash
./scripts/jenkins/environment-setup.sh [--help]
```

### start-services.sh
**Purpose:** Starts FastAPI microservices and verifies they are ready

**Features:**
- Uses modular service management script
- Comprehensive health checks on ports 8001, 8002
- Service restart capability
- Detailed debugging information

**Usage:**
```bash
./scripts/jenkins/start-services.sh [--debug] [--no-wait]
```

### setup-test-tools.sh
**Purpose:** Sets up Allure CLI and other testing tools

**Features:**
- Downloads and installs Allure CLI 2.24.0
- Validates system requirements (Java, curl, tar)
- Environment variable configuration
- Fallback handling for installation failures

**Usage:**
```bash
./scripts/jenkins/setup-test-tools.sh [--allure-version VER] [--install-dir DIR] [--force-reinstall]
```

### run-api-tests.sh
**Purpose:** Executes API tests with comprehensive reporting

**Features:**
- Runs pytest with JUnit XML, HTML, JSON, and Allure reporting
- Code coverage analysis
- Enhanced test result validation
- Allure generation debugging

**Usage:**
```bash
./scripts/jenkins/run-api-tests.sh [--test-files FILE...] [--no-coverage] [--fast]
```

**Default test files:**
- `tests/test_user_service.py`
- `tests/test_task_service.py`

### run-load-tests.sh
**Purpose:** Executes load tests using Locust and pytest

**Features:**
- Dual load testing approach (Locust + pytest)
- Service availability verification
- Configurable test parameters
- Fallback dummy results for pipeline continuity

**Usage:**
```bash
./scripts/jenkins/run-load-tests.sh [USERS] [SPAWN_RATE] [DURATION]
./scripts/jenkins/run-load-tests.sh [--locust-only] [--pytest-only]
```

**Default parameters:**
- Users: 20
- Spawn rate: 2
- Duration: 60s

### generate-allure-reports.sh
**Purpose:** Generates Allure HTML reports with Jenkins integration

**Features:**
- Multi-tier Allure CLI detection (workspace, system)
- Comprehensive HTML report generation
- Jenkins CSP-compliant wrapper creation
- Sample result generation for debugging

**Usage:**
```bash
./scripts/jenkins/generate-allure-reports.sh [--results-dir DIR] [--report-dir DIR] [--force]
```

### publish-allure-results.sh
**Purpose:** Publishes Allure test results via Jenkins plugin in post-build phase

**Features:**
- Auto-detects Allure CLI installation (system, Jenkins tools, or specified path)
- Validates and analyzes allure-results directory
- Generates HTML reports with comprehensive verification
- Creates Jenkins CSP-compliant wrapper pages
- Enhanced error handling and detailed logging
- Support for multiple Allure installation paths

**Usage:**
```bash
./scripts/jenkins/publish-allure-results.sh [allure-path]
```

**Parameters:**
- `allure-path` (optional): Specific path to Allure CLI binary

**Examples:**
```bash
# Auto-detect Allure CLI
./scripts/jenkins/publish-allure-results.sh

# Use specific Allure installation
./scripts/jenkins/publish-allure-results.sh /usr/local/bin/allure

# Use Jenkins tools Allure
./scripts/jenkins/publish-allure-results.sh ${WORKSPACE}/jenkins-tools/allure-2.24.0/bin/allure
```

### cleanup-resources.sh
**Purpose:** Cleans up services, processes, and temporary files

**Features:**
- Modular service shutdown using manage_services.sh
- Fallback process cleanup by port and name
- Temporary file and cache cleanup
- Verification of cleanup completion

**Usage:**
```bash
./scripts/jenkins/cleanup-resources.sh [--force] [--ports-only] [--files-only] [--status]
```

## 🔧 Configuration

### Environment Variables

Scripts respect these environment variables:

| Variable | Description | Default |
|----------|-------------|---------|
| `WORKSPACE` | Jenkins workspace directory | `$(pwd)` |
| `BUILD_NUMBER` | Jenkins build number | - |
| `GIT_BRANCH` | Git branch name | - |
| `ALLURE_BIN` | Path to Allure CLI binary | Auto-detected |
| `ALLURE_VERSION` | Allure CLI version to install | `2.24.0` |

### Dependencies

Each script validates its dependencies and provides clear error messages:

- **Python 3.x** with pip
- **Virtual environment support** (venv)
- **curl** for downloads
- **Java** for Allure CLI
- **lsof** for port management (optional but recommended)

## 📊 Output and Artifacts

### Generated Reports
- **JUnit XML:** `test-reports/junit-results.xml`
- **HTML Reports:** `test-reports/*.html`
- **Coverage:** `test-reports/coverage/`
- **Allure Results:** `allure-results/`
- **Allure HTML:** `allure-report/`

### Log Levels
Scripts use color-coded logging:
- 🔵 **INFO:** General information
- 🟢 **OK/SUCCESS:** Successful operations
- 🟡 **WARN:** Warnings (non-fatal issues)
- 🔴 **ERROR:** Errors (fatal issues)

## 🐛 Debugging

Each script includes extensive debugging capabilities:

1. **Verbose output** with `--debug` flag (where available)
2. **Detailed error messages** with context
3. **Environment validation** and reporting
4. **Health checks** and verification steps
5. **Cleanup verification** and status reporting

### Common Issues

**Service startup failures:**
```bash
./scripts/jenkins/start-services.sh --debug
```

**Allure generation issues:**
```bash
./scripts/jenkins/generate-allure-reports.sh --sample-only
```

**Process cleanup issues:**
```bash
./scripts/jenkins/cleanup-resources.sh --status
```

## 🔄 Integration with Jenkinsfile

These scripts are designed to replace inline shell commands in the Jenkinsfile:

```groovy
// Before: Inline shell script
sh """#!/bin/bash
    # ... complex shell script
"""

// After: Modular script call
sh './scripts/jenkins/environment-setup.sh'
```

## 🧪 Testing Scripts Locally

Scripts can be tested locally outside of Jenkins:

```bash
# Test environment setup
./scripts/jenkins/environment-setup.sh

# Test with different configurations
./scripts/jenkins/setup-test-tools.sh --allure-version 2.23.0

# Test cleanup without affecting services
./scripts/jenkins/cleanup-resources.sh --files-only
```

## 📝 Best Practices

1. **Always run from project root** directory
2. **Check script output** for warnings and errors
3. **Use appropriate flags** for different environments
4. **Verify dependencies** before running scripts
5. **Review logs** for debugging information

## 🔐 Security Considerations

- Scripts use **set -e** for fail-fast behavior
- **Input validation** for parameters
- **Safe cleanup** with verification steps
- **No hardcoded credentials** or secrets
- **Proper file permissions** (executable only)

## 📚 References

- [Jenkins Pipeline Documentation](https://www.jenkins.io/doc/book/pipeline/)
- [Allure Framework](https://docs.qameta.io/allure/)
- [pytest Documentation](https://docs.pytest.org/)
- [Locust Documentation](https://locust.io/)

---

## 🎯 Pipeline Modernization Status

✅ **COMPLETED:**
- All 8 shell scripts created and made executable
- Comprehensive documentation and usage examples provided  
- Error handling, color-coded logging, and debugging implemented
- Jenkins integration ready and tested
- **Jenkinsfile fully updated to use modular scripts**
- All pipeline stages now use dedicated shell scripts instead of inline commands
- Post-build cleanup and Allure processing use modular approach
- Enhanced maintainability, reusability, and debugging capabilities

🎉 **SUCCESS:** The Jenkins pipeline has been successfully converted from inline shell commands to reusable, maintainable script modules!

**Benefits achieved:**
- ✅ Improved maintainability through script separation
- ✅ Enhanced debugging with color-coded logging  
- ✅ Reusable scripts for local testing and other pipelines
- ✅ Comprehensive error handling and validation
- ✅ Better code organization and readability
- ✅ Easier troubleshooting and modification
- ✅ Complete modularization including post-build Allure processing

---

**Note:** These scripts are designed for the FastAPI microservice Jenkins pipeline and may require adaptation for other projects.