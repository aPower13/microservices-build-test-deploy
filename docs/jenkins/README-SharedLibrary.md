# Jenkins Shared Library

Reusable Jenkins pipeline functions for FastAPI microservices CI/CD automation.

## Library Structure

```
vars/
├── fastAPIBuild.groovy              # Main pipeline orchestrator
├── setupEnvironment.groovy          # Environment and checkout setup
├── setupPythonEnvironment.groovy    # Python environment management
├── setupAllureCLI.groovy           # Allure CLI installation
├── startMicroservices.groovy       # Service startup and health checks
├── runAPITests.groovy              # Comprehensive API testing
├── runLoadTests.groovy             # Load testing with Locust
├── evaluateQualityGates.groovy     # Quality gate evaluation
├── publishTestReports.groovy       # Test report publishing
├── publishLoadTestReports.groovy   # Load test report publishing
└── cleanupResources.groovy         # Resource cleanup
```

## Usage

### Basic Pipeline (Jenkinsfile.shared)

```groovy
@Library('fastapi-microservice') _

pipeline {
    agent any
    
    stages {
        stage('Environment Setup') {
            steps {
                script {
                    setupEnvironment()
                    setupPythonEnvironment()
                    setupAllureCLI()
                }
            }
        }
        
        stage('Start Services') {
            steps {
                script {
                    startMicroservices()
                }
            }
        }
        
        stage('API Tests') {
            steps {
                script {
                    runAPITests([
                        enableJUnitReports: true,
                        enableAllureReports: true,
                        enableCoverage: true
                    ])
                }
            }
        }
        
        stage('Load Tests') {
            steps {
                script {
                    runLoadTests()
                }
            }
        }
        
        stage('Quality Gates') {
            steps {
                script {
                    evaluateQualityGates()
                }
            }
        }
    }
    
    post {
        always {
            script {
                publishTestReports()
                publishLoadTestReports()
                cleanupResources()
            }
        }
    }
}
```

### All-in-One Pipeline

```groovy
@Library('fastapi-microservice') _

pipeline {
    agent any
    stages {
        stage('Build and Test') {
            steps {
                script {
                    // Single function call for complete pipeline
                    fastAPIBuild([
                        pythonVersion: '3.11',
                        minPassRate: 85,
                        enableLoadTests: true,
                        loadTestDuration: 60
                    ])
                }
            }
        }
    }
}
```

## Function Reference

### setupEnvironment()
Sets up build environment and performs git checkout.

**Parameters:**
- `displayBuildInfo` (boolean, default: true) - Show build information
- `checkDuplicates` (boolean, default: true) - Check for duplicate builds

### setupPythonEnvironment(config)
Configures Python environment and installs dependencies.

**Parameters:**
- `pythonVersion` (string, default: '3.11') - Python version to use
- `requirements` (list, default: auto-detected) - Requirements files to install
- `virtualEnv` (boolean, default: true) - Use virtual environment
- `upgradePip` (boolean, default: true) - Upgrade pip before installing

### setupAllureCLI(config)
Installs and configures Allure CLI for report generation.

**Parameters:**
- `version` (string, default: '2.24.0') - Allure CLI version
- `installDir` (string, default: '/tmp/allure') - Installation directory

### startMicroservices(config)
Starts FastAPI microservices with health checks.

**Parameters:**
- `services` (list) - Service configurations:
  ```groovy
  [
      [name: 'user-service', port: 8002, dir: 'user-service'],
      [name: 'task-service', port: 8001, dir: 'task-service']
  ]
  ```
- `maxRetries` (integer, default: 5) - Maximum startup retry attempts
- `retryDelay` (integer, default: 3) - Delay between retries in seconds

### runAPITests(config)
Executes comprehensive API testing with multiple report formats.

**Parameters:**
- `testDirs` (list, default: auto-detected) - Test directories
- `enableJUnitReports` (boolean, default: true) - Generate JUnit XML reports
- `enableHtmlReports` (boolean, default: true) - Generate HTML reports
- `enableAllureReports` (boolean, default: true) - Generate Allure reports
- `enableCoverage` (boolean, default: true) - Enable code coverage
- `enableEnhancedAnalytics` (boolean, default: true) - Enhanced analytics
- `coverageMinimum` (integer, default: 80) - Minimum coverage percentage
- `maxWorkers` (integer, default: 4) - Parallel test workers

### runLoadTests(config)
Performs load testing using Locust framework.

**Parameters:**
- `duration` (integer, default: 30) - Test duration in seconds
- `maxUsers` (integer, default: 10) - Maximum concurrent users
- `rampUpTime` (integer, default: 10) - Ramp-up time in seconds
- `targetUrl` (string, default: 'http://localhost:8002') - Target URL

### evaluateQualityGates(config)
Evaluates quality gates and generates quality reports.

**Parameters:**
- `minPassRate` (integer, default: 80) - Minimum test pass rate percentage
- `maxFailures` (integer, default: 5) - Maximum allowed test failures
- `requireAllServices` (boolean, default: true) - Require all services to be tested
- `failOnQualityGate` (boolean, default: false) - Fail pipeline on quality issues

### publishTestReports(config)
Publishes test reports to Jenkins with multiple formats.

**Parameters:**
- `enableJUnitReports` (boolean, default: true) - Publish JUnit results
- `enableAllureReports` (boolean, default: true) - Publish Allure reports
- `enableCoverage` (boolean, default: true) - Publish coverage reports

### publishLoadTestReports()
Publishes load test reports and performance insights.

### cleanupResources(config)
Cleans up services and temporary files.

**Parameters:**
- `services` (list) - Services to stop (same format as startMicroservices)
- `archiveLogs` (boolean, default: true) - Archive service logs
- `cleanupWorkspace` (boolean, default: false) - Clean workspace files

## Report Types Generated

### 1. JUnit XML Reports
- **Location:** `test-reports/junit-results.xml`
- **Jenkins Integration:** Published to Jenkins test results
- **Content:** Test results compatible with Jenkins test result publisher

### 2. HTML Test Reports
- **Location:** `test-reports/comprehensive_api_test_report.html`
- **Content:** Detailed test results with service breakdowns
- **Service-specific:** Individual reports per service

### 3. Allure Reports
- **Location:** `allure-report/index.html`
- **Content:** Interactive test reports with trends and analytics
- **Jenkins Integration:** Via Allure Jenkins plugin

### 4. Coverage Reports
- **Location:** `test-reports/coverage/index.html`
- **Content:** Code coverage analysis with line-by-line details

### 5. Load Test Reports
- **Location:** `test-reports/load_test_report.html`
- **Content:** Performance metrics, response times, error rates
- **CSV Data:** Detailed statistics in CSV format

### 6. Quality Gate Reports
- **Location:** `test-reports/quality_gate_report.html`
- **Content:** Quality metrics evaluation and recommendations

### 7. Enhanced Analytics
- **Location:** `test-reports/jenkins_summary.json`
- **Content:** Synthetic test generation and service-level analytics

## Installation

1. **Create Shared Library in Jenkins:**
   - Go to "Manage Jenkins" → "Configure System"
   - Add a new "Global Pipeline Libraries"
   - Name: `fastapi-microservice`
   - Source Code Management: Git
   - Repository URL: Your repository URL
   - Credentials: As needed

2. **Configure Library in Pipeline:**
   ```groovy
   @Library('fastapi-microservice') _
   ```

3. **Required Jenkins Plugins:**
   - Pipeline: Groovy
   - HTML Publisher
   - JUnit
   - Allure Jenkins Plugin (optional but recommended)
   - Build Timeout

## Configuration Examples

### High-Performance Configuration
```groovy
runAPITests([
    maxWorkers: 8,
    coverageMinimum: 90,
    enableEnhancedAnalytics: true
])

runLoadTests([
    duration: 120,
    maxUsers: 50,
    rampUpTime: 30
])

evaluateQualityGates([
    minPassRate: 95,
    maxFailures: 2,
    failOnQualityGate: true
])
```

### Development Configuration
```groovy
runAPITests([
    maxWorkers: 2,
    coverageMinimum: 70,
    enableAllureReports: false
])

runLoadTests([
    duration: 15,
    maxUsers: 5
])

evaluateQualityGates([
    minPassRate: 70,
    maxFailures: 10,
    failOnQualityGate: false
])
```

## Environment Variables

The library sets and uses these environment variables:

- `PYTHONUNBUFFERED=1` - Unbuffered Python output
- `PYTHONDONTWRITEBYTECODE=1` - Prevent .pyc file generation
- `PYTHONPATH=${WORKSPACE}` - Python module search path
- `ALLURE_HOME` - Allure installation directory
- `ALLURE_BIN` - Allure executable path

## Troubleshooting

### Common Issues

1. **Services Won't Start:**
   - Check port conflicts: `lsof -i :8001,8002`
   - Verify requirements.txt files exist
   - Check Python environment setup

2. **Test Reports Missing:**
   - Verify test directories contain valid tests
   - Check pytest configuration
   - Ensure test-reports directory is created

3. **Allure Reports Not Generating:**
   - Check Allure CLI installation
   - Verify allure-results directory exists
   - Check Allure Jenkins plugin configuration

4. **Quality Gates Failing:**
   - Review test pass rates in console output
   - Check quality_gate_report.html for details
   - Adjust quality gate thresholds if needed

### Debug Mode

Enable debug logging by adding to pipeline:
```groovy
environment {
    JENKINS_DEBUG = 'true'
}
```

## Migration from Original Jenkinsfile

To migrate from the original Jenkinsfile:

1. **Copy existing Jenkinsfile** to `Jenkinsfile.backup`
2. **Replace with shared library version:**
   ```bash
   cp Jenkinsfile.shared Jenkinsfile
   ```
3. **Test with a feature branch** before deploying to main
4. **Customize parameters** as needed for your environment

The shared library maintains all functionality of the original pipeline while providing:
- Better maintainability
- Reusable components
- Consistent error handling
- Enhanced configuration options
- Improved logging and debugging

## Support

For issues or questions:
1. Check Jenkins console output for detailed error messages
2. Review generated reports in `test-reports/` directory
3. Check service logs in `test-reports/service-logs/`
4. Verify shared library configuration in Jenkins

## Version History

- **v1.0**: Initial shared library implementation
  - Complete pipeline functionality
  - JUnit XML report support
  - Enhanced error handling and logging
  - Modular design with 10 reusable functions
  - Comprehensive documentation and examples