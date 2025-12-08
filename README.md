# FastAPI Microservices

This is a production-ready FastAPI microservices demonstration project that showcases best practices for building, testing, and deploying modern Python web services. It features two independent microservices (task and user management) with comprehensive automated testing including unit tests, integration tests, and load testing using Locust. The project emphasizes CI/CD automation with Jenkins integration, quality gates, and rich test reporting through Allure, achieving 90%+ code coverage while demonstrating how to properly structure, test, and monitor microservices in a production environment.

## 🌟 Features

- **🔧 Microservices Architecture**: Independent user and task management services
- **🧪 Comprehensive Testing**: Unit, integration, and load testing with 90%+ coverage
- **📊 Load Testing**: Locust-based performance testing with multiple scenarios
- **🔄 CI/CD Ready**: Jenkins integration with automated quality gates
- **📈 Advanced Reporting**: Allure test reporting with rich visualizations
- **🐳 Container Ready**: Docker configurations for deployment

## 🏗️ Architecture

### Task Service (Port 8001)
- **Purpose**: Task management and CRUD operations
- **Database**: SQLite with Task model (id, title, description)
- **API**: http://localhost:8001 | **Docs**: http://localhost:8001/docs

### User Service (Port 8002) 
- **Purpose**: User management and CRUD operations
- **Database**: SQLite with User model (id, username, email, full_name)
- **API**: http://localhost:8002 | **Docs**: http://localhost:8002/docs

## 🚀 Quick Start

### 1. Setup Environment
```bash
git clone https://github.com/aPower13/microservices-build-test-deploy.git
cd microservices-build-test-deploy

python -m venv .venv
source .venv/bin/activate  # On Windows: .venv\Scripts\activate
pip install -r requirements.txt
```

### 2. Start Services
```bash
# Start both services with health checks
./start_services.sh start

# Check status
./start_services.sh status

# View logs
./start_services.sh logs
```

### 3. Run Tests
```bash
# Run all tests with Allure reporting
./run_tests.sh --allure

# Run load tests
./run_load_tests.sh comprehensive
```

## 📊 Service Management

| Command | Description |
|---------|-------------|
| `./start_services.sh start` | Start both services |
| `./start_services.sh stop` | Stop services |
| `./start_services.sh restart` | Restart services |
| `./start_services.sh status` | Show status |
| `./start_services.sh logs` | View logs |

## 🧪 Testing

```bash
# Run all tests with Allure reports
./run_tests.sh --allure

# Run specific test types
pytest tests/test_task_service.py -v
pytest tests/test_user_service.py -v

# Run with coverage
pytest tests/ --cov=user-service/app --cov=task-service/app
```

## 📊 Load Testing

```bash
# Quick baseline test (10 users, 60s)
./run_load_tests.sh quick

# Comprehensive test (25 users, 5m)
./run_load_tests.sh comprehensive

# Spike test (50 users, 3m)
./run_load_tests.sh spike

# Throughput test (100 users, 10m)
./run_load_tests.sh throughput

# Legacy patterns test (15 users, 2m)
./run_load_tests.sh legacy

# Multi-host test (20 users, 4m)
./run_load_tests.sh multihost

# Get help
./run_load_tests.sh help
```

## 🔌 API Endpoints

### Task Service (Port 8001)
- `GET /` - Health check
- `POST /tasks/` - Create task
- `GET /tasks/{task_id}` - Get task
- `GET /docs` - API documentation

### User Service (Port 8002)
- `GET /` - Health check  
- `POST /users/` - Create user
- `GET /users/{user_id}` - Get user
- `GET /docs` - API documentation

## 📁 Project Structure

```
📁 microservices-build-test-deploy/
├── 📄 README.md                           # Main project documentation
├── 📁 user-service/                       # User management microservice
├── 📁 task-service/                       # Task management microservice
├── 📁 tests/                              # Test suites
├── 📁 locust-load-tests/                  # Load testing framework
│   └── 📄 README.md                       # Load testing guide
├── 📁 scripts/                            # Management and CI/CD scripts
│   ├── 📄 README.md                       # Scripts overview
│   └── 📁 jenkins/                        # Jenkins pipeline scripts
│       └── 📄 README.md                   # Pipeline documentation
├── 📁 jenkins/                            # CI/CD configuration
│   └── 📄 README.md                       # Jenkins setup guide
└── 📁 docs/                               # Core documentation
    ├── 📄 INDEX.md                        # Quick reference guide
    ├── 📄 README.md                       # Documentation overview
    ├── 📁 jenkins/                        # CI/CD documentation
    │   ├── 📄 JENKINS_SHARED_LIBRARY_SETUP.md
    │   └── 📄 README-SharedLibrary.md
    ├── 📁 allure/                         # Test reporting
    │   ├── 📄 ALLURE_SETUP.md
    │   ├── 📄 ALLURE_REPORTING.md
    │   └── 📄 ALLURE_LOAD_TESTING_INTEGRATION.md
    ├── 📁 testing/                        # Testing guides
    │   ├── 📄 CSV_DRIVEN_TESTING.md
    │   └── 📄 LOCUST_LOAD_TESTING.md
    └── 📄 pipeline-architecture.md        # Architecture overview
```

## 📚 Documentation

- **Setup Guide**: [docs/README.md](./docs/README.md)
- **Load Testing**: [locust-load-tests/README.md](./locust-load-tests/README.md)
- **Jenkins CI/CD**: [scripts/jenkins/README.md](./scripts/jenkins/README.md)

## 📄 License

MIT License - see [LICENSE](LICENSE) file for details.

---

**🚀 Ready to start building? Run `./start_services.sh start` and visit http://localhost:8001/docs**