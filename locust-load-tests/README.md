# Load Testing Framework

Modern Locust-based load testing framework for FastAPI microservices with configurable scenarios and comprehensive reporting.

## �� Features

- **Configurable Think Time**: Override via command line, environment, or YAML
- **Multiple Test Scenarios**: Spike, throughput, comprehensive, legacy, and multi-host testing
- **Service-Specific Testing**: Separate behaviors for user and task services
- **Priority Configuration**: Command line > Environment > YAML > Defaults

## 📁 Structure

```
locust-load-tests/
├── core/                  # Base framework components
├── user_behaviors/        # User behavior patterns  
├── load_shapes/          # Load pattern definitions
├── scenarios/            # Complete test scenarios
├── config/              # Configuration files
└── README.md           # This file
```

## 🚀 Quick Start

### Basic Usage

```bash
# Run via unified script (recommended)
../run_load_tests.sh comprehensive

# Direct Locust usage
locust -f scenarios/comprehensive_test.py --users 25 --spawn-rate 5

# With custom think time
locust -f scenarios/spike_test.py --think-time 2.0 --users 50
```

### Available Test Scenarios

- **`comprehensive_test.py`** - Full feature testing (25 users, 5m)
- **`spike_test.py`** - Spike load testing (50 users, 3m) 
- **`throughput_test.py`** - Sustained load testing (100 users, 10m)
- **`legacy_microservice_test.py`** - Original test patterns (15 users, 2m)
- **`multihost_test.py`** - Cross-service workflows (20 users, 4m)

## ⚙️ Configuration

### Command Line Arguments

| Argument | Description | Default |
|----------|-------------|---------|
| `--think-time` | Think time between requests (seconds) | 1.0 |
| `--user-service-url` | User service URL | http://localhost:8002 |
| `--task-service-url` | Task service URL | http://localhost:8001 |

### Environment Variables

```bash
export LOCUST_THINK_TIME=2.0
export LOCUST_USER_SERVICE_URL="http://localhost:8002"
export LOCUST_TASK_SERVICE_URL="http://localhost:8001"
```

### YAML Configuration

```yaml
load_test_config:
  think_time: 1.5
  target_users: 100
  spawn_rate: 10
```

## 📊 Usage Examples

```bash
# Quick comprehensive test
locust -f scenarios/comprehensive_test.py --users 25 --run-time 5m

# Spike testing with custom parameters
locust -f scenarios/spike_test.py --users 50 --spawn-rate 10 --run-time 3m

# Throughput testing  
locust -f scenarios/throughput_test.py --users 100 --run-time 10m

# Multi-host cross-service testing
locust -f scenarios/multihost_test.py --users 20 --run-time 4m
```

## 🔧 Integration

This framework integrates with:
- **Main test runner**: `../run_load_tests.sh` 
- **Jenkins CI/CD**: `../scripts/jenkins/run-load-tests.sh`
- **Quality gates**: Automated performance validation
- **Reporting**: HTML reports and CSV statistics

For complete usage instructions, see the main project [README.md](../README.md).
