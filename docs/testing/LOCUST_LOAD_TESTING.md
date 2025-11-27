# Load Testing with Locust

## 🚀 Overview

This project includes comprehensive load testing capabilities using **Locust** for modern, Python-native performance testing. The load testing suite covers both FastAPI microservices with various testing scenarios designed for real-world usage patterns.

## 📦 Framework

- **Locust**: Modern load testing framework
- **Python-native**: Written in pure Python for better integration
- **Async/await support**: Compatible with FastAPI's async patterns
- **Real-time monitoring**: Built-in web UI for monitoring tests

## 🏗️ Test Structure

### Test Scenarios

1. **Baseline Test** (`scenarios/baseline_test.py`)
   - Simulates normal user behavior
   - Tests both Task Service and User Service endpoints
   - Validates response times and error rates

2. **Comprehensive Test** (`scenarios/comprehensive_test.py`)
   - Advanced multi-service testing
   - Complex user workflows
   - Cross-service dependencies

3. **Spike Test** (`scenarios/spike_test.py`)
   - Tests system behavior under sudden load spikes
   - Baseline → Spike → Recovery pattern
   - Validates system resilience

### Test Execution

```bash
# Quick baseline test (10 users, 60 seconds)
./run_load_tests.sh quick

# Comprehensive test (25 users, 5 minutes)
./run_load_tests.sh comprehensive

# Spike test (50 users, 3 minutes)
./run_load_tests.sh spike

# Custom test with prompts
./run_load_tests.sh custom
```

### Direct Locust Usage

```bash
cd locust-load-tests

# Run with Locust web UI (interactive)
locust -f scenarios/baseline_test.py --host=http://localhost

# Headless mode with specific parameters
locust -f scenarios/baseline_test.py \
    --users 10 \
    --spawn-rate 2 \
    --run-time 60s \
    --headless \
    --html results.html
```

## 📊 Test Results

### Output Files

- **HTML Report**: Comprehensive web-based report with graphs
- **CSV Data**: Raw statistics for further analysis
- **Console Output**: Real-time test progress and summary

### Results Location

All test results are saved in the `load_test_results/` directory with timestamps:
- `load_test_results/quick_test_YYYYMMDD_HHMMSS/`
- `load_test_results/comprehensive_test_YYYYMMDD_HHMMSS/`
- `load_test_results/spike_test_YYYYMMDD_HHMMSS/`

## 🎯 Key Metrics

### Performance Indicators

1. **Response Times**: P50, P95, P99 percentiles
2. **Request Rate**: Requests per second (RPS)
3. **Failure Rate**: Percentage of failed requests
4. **Concurrent Users**: Number of simulated users
5. **Throughput**: Data transfer rates

### Service Endpoints Tested

**Task Service (Port 8001):**
- `GET /` - Health check
- `GET /tasks/` - List tasks
- `POST /tasks/` - Create task
- `GET /tasks/{task_id}` - Get specific task
- `PUT /tasks/{task_id}` - Update task
- `DELETE /tasks/{task_id}` - Delete task

**User Service (Port 8002):**
- `GET /` - Health check
- `GET /users/` - List users
- `POST /users/` - Create user
- `GET /users/{user_id}` - Get specific user
- `PUT /users/{user_id}` - Update user
- `DELETE /users/{user_id}` - Delete user

## 🔧 Configuration

### Environment Variables

```bash
# Service URLs (defaults)
export USER_SERVICE_URL="http://localhost:8002"
export TASK_SERVICE_URL="http://localhost:8001"

# Non-interactive mode for CI/CD
export NON_INTERACTIVE=true
```

### Locust Configuration

Test parameters are configured directly in the Python test files:

```python
class WebsiteUser(HttpUser):
    wait_time = between(1, 3)  # Wait time between requests
    host = "http://localhost:8001"  # Target host
    
    def on_start(self):
        # Setup logic (runs once per user)
        pass
    
    @task(3)  # Weight of 3 (3x more likely than weight 1)
    def get_tasks(self):
        self.client.get("/tasks/")
```

## 🚀 Getting Started

### Prerequisites

1. **Services Running**: Ensure both microservices are active
   ```bash
   ./start_services.sh start
   ```

2. **Dependencies**: Install Locust if not already installed
   ```bash
   pip install locust
   ```

### Quick Start

1. **Run Quick Test**:
   ```bash
   ./run_load_tests.sh quick
   ```

2. **Check Results**: Open the generated HTML report
   ```bash
   open load_test_results/quick_test_*/quick_test_report.html
   ```

3. **Analyze Metrics**: Review CSV files for detailed analysis
   ```bash
   cat load_test_results/quick_test_*/*_stats.csv
   ```

## 🎛️ Advanced Usage

### Custom Test Parameters

For fine-tuned control, run Locust directly:

```bash
cd locust-load-tests

# Advanced spike testing
locust -f scenarios/spike_test.py \
    --users 100 \
    --spawn-rate 20 \
    --run-time 300s \
    --headless \
    --html ../results/spike_advanced.html \
    --csv ../results/spike_advanced \
    --logfile ../results/spike.log \
    --loglevel INFO
```

### Multiple Scenario Testing

Run different scenarios in sequence:

```bash
# Baseline → Spike → Recovery testing pattern
./run_load_tests.sh quick
sleep 30
./run_load_tests.sh spike
sleep 30
./run_load_tests.sh quick
```

## 📈 Performance Benchmarks

### Expected Performance

**Baseline Test Results:**
- **RPS**: 3-5 requests per second (normal load)
- **Response Time**: < 100ms for simple endpoints
- **Failure Rate**: 0% under normal conditions

**Spike Test Results:**
- **Peak RPS**: 20-30 requests per second
- **Recovery Time**: < 30 seconds to baseline
- **Error Rate**: < 1% during spike

### Optimization Tips

1. **Connection Pooling**: Reuse HTTP connections
2. **Database Optimization**: Monitor database query performance
3. **Caching**: Implement Redis or in-memory caching
4. **Load Balancing**: Distribute load across multiple instances

## 🐛 Troubleshooting

### Common Issues

1. **Services Not Running**
   ```
   Error: User Service (port 8002) is not running!
   Solution: ./start_services.sh start
   ```

2. **Import Errors**
   ```
   ImportError: No module named 'locust'
   Solution: pip install locust
   ```

3. **Permission Denied**
   ```
   Permission denied: ./run_load_tests.sh
   Solution: chmod +x run_load_tests.sh
   ```

### Debug Mode

Enable verbose logging:

```bash
cd locust-load-tests
locust -f scenarios/baseline_test.py --loglevel DEBUG
```

## 🔗 Integration

### CI/CD Pipeline

The load testing framework supports automated execution:

```bash
# Non-interactive mode for CI/CD
NON_INTERACTIVE=true ./run_load_tests.sh comprehensive
```

### Result Analysis

Results can be integrated with monitoring tools:
- **Grafana**: Import CSV data for visualization
- **Jenkins**: Archive HTML reports as build artifacts
- **Slack/Teams**: Send notifications with test summaries

This modern Locust-based approach provides better Python integration, clearer metrics, and easier customization compared to previous BZT-based solutions.