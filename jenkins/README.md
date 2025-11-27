# Jenkins CI/CD Configuration

Jenkins pipeline configuration and automation scripts for FastAPI microservices.

## �� Pipeline Overview

The Jenkins pipeline provides automated CI/CD with the following stages:

1. **Environment Setup** - Python environment and dependency installation
2. **Start Services** - Launch microservices with health checks
3. **API Tests** - Test suite execution with reporting
4. **Load Testing** - Performance testing with Locust
5. **Quality Gates** - Automated quality evaluation

## 🚨 Quality Gates

- **API Tests**: 100% pass rate required
- **Load Tests**: <2000ms response time, >50 req/s throughput, <1% error rate
- **Coverage**: Comprehensive test coverage verification

## 📁 Configuration Files

- `jenkins-job-config.xml` - Jenkins job configuration
- `pipeline-config.yaml` - Pipeline parameters
- `quality-gate-validator.sh` - Quality gate validation
- `install-jenkins.sh` - Jenkins installation script
- `webhook-config.sh` - Webhook configuration

## 🚀 Usage

See the main [README.md](../README.md) for setup instructions.

For Jenkins shared library functions, see [../docs/jenkins/](../docs/jenkins/).
