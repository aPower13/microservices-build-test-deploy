import pytest
import sys
import os
import allure
import pandas as pd
from pathlib import Path
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker

# Setup task service imports with isolated module loading
project_root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
task_service_path = os.path.join(project_root, "task-service")

# Use a more robust approach: temporarily add path and import as package with cleanup
def import_task_service():
    """Import task service components with proper package handling"""
    # Store original sys.path and modules
    original_path = sys.path.copy()
    original_modules = set(sys.modules.keys())
    
    try:
        # Add task service to path
        sys.path.insert(0, task_service_path)
        
        # Import the modules
        import importlib
        database_mod = importlib.import_module('app.database')
        model_mod = importlib.import_module('app.model') 
        schema_mod = importlib.import_module('app.schema')
        main_mod = importlib.import_module('app.main')
        
        # Extract what we need immediately
        components = {
            'app': main_mod.app,
            'get_db': database_mod.get_db,
            'Base': database_mod.Base,
            'model': model_mod,
            'schema': schema_mod
        }
        
        return components
        
    finally:
        # Clean up: remove task service modules from sys.modules to avoid conflicts
        current_modules = set(sys.modules.keys())
        new_modules = current_modules - original_modules
        for mod_name in new_modules:
            if mod_name.startswith('app.') or mod_name == 'app':
                sys.modules.pop(mod_name, None)
        
        # Restore original sys.path
        sys.path[:] = original_path

# Import task service components
task_components = import_task_service()
task_app = task_components['app']
task_get_db = task_components['get_db'] 
TaskBase = task_components['Base']
task_model = task_components['model']
task_schema = task_components['schema']

# CSV Data Loading Functions
def load_csv_test_data(csv_filename):
    """Load test data from CSV file"""
    csv_path = Path(__file__).parent / "data" / csv_filename
    if not csv_path.exists():
        raise FileNotFoundError(f"CSV file not found: {csv_path}")
    
    df = pd.read_csv(csv_path)
    # Convert DataFrame to list of dictionaries for pytest parameterization
    return [row.to_dict() for _, row in df.iterrows()]

def get_task_test_data():
    """Get valid task test data from CSV"""
    return load_csv_test_data("tasks_test_data.csv")

def get_invalid_task_test_data():
    """Get invalid task test data from CSV"""
    return load_csv_test_data("tasks_invalid_data.csv")

# Dynamic Test Data Generators
def generate_valid_task_data(title_suffix="", description_prefix="Test"):
    """Generate valid task data dynamically"""
    import time
    timestamp = int(time.time() * 1000000)  # microsecond timestamp for uniqueness
    return {
        "title": f"Test Task{title_suffix}_{timestamp}",
        "description": f"{description_prefix} task description {timestamp}"
    }

def generate_task_data_for_read():
    """Generate task data specifically for read tests"""
    import time
    timestamp = int(time.time() * 1000000)
    return {
        "title": f"Read Task {timestamp}",
        "description": f"Task for reading test {timestamp}"
    }

def generate_multiple_tasks_data(count=3):
    """Generate multiple task data entries"""
    import time
    base_timestamp = int(time.time() * 1000000)
    return [
        {
            "title": f"Task {i} {base_timestamp}",
            "description": f"Description {i} {base_timestamp}"
        }
        for i in range(1, count + 1)
    ]

# Test database URL
TEST_DATABASE_URL = "sqlite:///./test_tasks.db"

# Create test engine
test_engine = create_engine(TEST_DATABASE_URL, connect_args={"check_same_thread": False})
TestingSessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=test_engine)


def override_get_db():
    """Override database dependency for tests"""
    try:
        db = TestingSessionLocal()
        yield db
    finally:
        db.close()


@pytest.fixture(scope="module")
def test_client():
    """Create a test client for the task service"""
    # Create test database tables
    TaskBase.metadata.create_all(bind=test_engine)
    
    # Override the database dependency
    task_app.dependency_overrides[task_get_db] = override_get_db
    
    # Create test client
    client = TestClient(task_app)
    yield client
    
    # Cleanup
    task_app.dependency_overrides.clear()


@pytest.fixture(autouse=True)
def cleanup_db():
    """Clean up database before each test"""
    yield
    # Clean up database after each test
    TaskBase.metadata.drop_all(bind=test_engine)
    TaskBase.metadata.create_all(bind=test_engine)


@allure.epic("FastAPI Microservices")
@allure.feature("Task Service")
@allure.story("Task CRUD Operations")
class TestTaskService:
    """Test cases for the Task Service API"""
    
    @allure.title("Test Task Service Root Endpoint")
    @allure.description("Verify that the task service root endpoint returns welcome message")
    @allure.severity(allure.severity_level.CRITICAL)
    def test_read_root(self, test_client):
        """Test the root endpoint"""
        with allure.step("Send GET request to root endpoint"):
            response = test_client.get("/")
        
        with allure.step("Verify response status code is 200"):
            assert response.status_code == 200
        
        with allure.step("Verify response contains welcome message"):
            assert response.json() == {"message": "Welcome to the Task Service"}
    
    @allure.title("Create New Task Successfully")
    @allure.description("Test creating a new task with valid data")
    @allure.severity(allure.severity_level.CRITICAL)
    def test_create_task(self, test_client):
        """Test creating a new task"""
        task_data = generate_valid_task_data()
        
        with allure.step(f"Send POST request to create task: {task_data['title']}"):
            # Log request details
            allure.attach(
                f"POST /tasks/\nHeaders: Content-Type: application/json\nBody: {task_data}",
                "Request Details",
                allure.attachment_type.TEXT
            )
            response = test_client.post("/tasks/", json=task_data)
            
            # Log response details
            allure.attach(
                f"Status Code: {response.status_code}\nHeaders: {dict(response.headers)}\nBody: {response.text}",
                "Response Details",
                allure.attachment_type.TEXT
            )
        
        with allure.step("Verify response status code is 200"):
            assert response.status_code == 200
        
        with allure.step("Verify task data in response"):
            data = response.json()
            assert data["title"] == task_data["title"]
            assert data["description"] == task_data["description"]
            assert "id" in data
            assert data["id"] is not None
        
        allure.attach(str(data), "Created Task Data", allure.attachment_type.JSON)
    
    @allure.title("Validate Task Creation with Missing Fields")
    @allure.description("Test that task creation fails when required fields are missing")
    @allure.severity(allure.severity_level.NORMAL)
    def test_create_task_missing_fields(self, test_client):
        """Test creating a task with missing required fields"""
        # Generate base data dynamically
        base_task = generate_valid_task_data()
        
        test_cases = [
            ({"title": base_task["title"]}, "Missing description"),
            ({"description": base_task["description"]}, "Missing title"),
            ({}, "Empty request")
        ]
        
        for task_data, case_description in test_cases:
            with allure.step(f"Test case: {case_description}"):
                response = test_client.post("/tasks/", json=task_data)
                assert response.status_code == 422, f"Failed for {case_description}"
    
    @allure.title("Retrieve Task by ID")
    @allure.description("Test reading a task by its ID")
    @allure.severity(allure.severity_level.CRITICAL)
    def test_read_task(self, test_client):
        """Test reading a task by ID"""
        # Generate task data dynamically
        task_data = generate_task_data_for_read()
        
        with allure.step("Create a task to read"):
            create_response = test_client.post("/tasks/", json=task_data)
            assert create_response.status_code == 200
            created_task = create_response.json()
            task_id = created_task["id"]
            
            # Log task creation
            allure.attach(
                f"Created task with ID: {task_id}\nTask data: {created_task}",
                "Task Creation Log",
                allure.attachment_type.TEXT
            )
        
        with allure.step(f"Read task with ID: {task_id}"):
            # Log request details
            allure.attach(
                f"GET /tasks/{task_id}\nHeaders: Accept: application/json",
                "Read Request Details",
                allure.attachment_type.TEXT
            )
            response = test_client.get(f"/tasks/{task_id}")
            
            # Log response details
            allure.attach(
                f"Status Code: {response.status_code}\nHeaders: {dict(response.headers)}\nBody: {response.text}",
                "Read Response Details",
                allure.attachment_type.TEXT
            )
        
        with allure.step("Verify response status code is 200"):
            assert response.status_code == 200
        
        with allure.step("Verify task data matches"):
            data = response.json()
            assert data["id"] == task_id
            assert data["title"] == task_data["title"]
            assert data["description"] == task_data["description"]
        
        allure.attach(str(data), "Retrieved Task Data", allure.attachment_type.JSON)
    
    @allure.title("Handle Non-existent Task Request")
    @allure.description("Test that requesting a non-existent task returns 404")
    @allure.severity(allure.severity_level.NORMAL)
    def test_read_nonexistent_task(self, test_client):
        """Test reading a task that doesn't exist"""
        with allure.step("Request non-existent task with ID 999"):
            response = test_client.get("/tasks/999")
        
        with allure.step("Verify response status code is 404"):
            assert response.status_code == 404
        
        with allure.step("Verify error message"):
            assert response.json() == {"detail": "Task not found"}
    
    @allure.title("Create Multiple Tasks")
    @allure.description("Test creating multiple tasks and verify they have unique IDs")
    @allure.severity(allure.severity_level.NORMAL)
    def test_create_multiple_tasks(self, test_client):
        """Test creating multiple tasks"""
        # Generate multiple tasks data dynamically
        tasks_data = generate_multiple_tasks_data(3)
        
        created_tasks = []
        with allure.step("Create multiple tasks"):
            for i, task_data in enumerate(tasks_data, 1):
                with allure.step(f"Create task {i}: {task_data['title']}"):
                    # Log request details
                    allure.attach(
                        f"POST /tasks/\nHeaders: Content-Type: application/json\nBody: {task_data}",
                        f"Task {i} Creation Request",
                        allure.attachment_type.TEXT
                    )
                    
                    response = test_client.post("/tasks/", json=task_data)
                    
                    # Log response details
                    allure.attach(
                        f"Status Code: {response.status_code}\nHeaders: {dict(response.headers)}\nBody: {response.text}",
                        f"Task {i} Creation Response",
                        allure.attachment_type.TEXT
                    )
                    
                    assert response.status_code == 200
                    created_task = response.json()
                    created_tasks.append(created_task)
                    
                    # Log created task
                    allure.attach(
                        str(created_task),
                        f"Created Task {i} Data",
                        allure.attachment_type.JSON
                    )
        
        with allure.step("Verify all tasks have unique IDs"):
            task_ids = [task["id"] for task in created_tasks]
            assert len(set(task_ids)) == len(task_ids)
            
            allure.attach(
                f"Task IDs: {task_ids}\nUnique IDs: {len(set(task_ids))}\nTotal tasks: {len(task_ids)}",
                "Task ID Uniqueness Check",
                allure.attachment_type.TEXT
            )
        
        with allure.step("Verify all tasks can be retrieved"):
            for i, task in enumerate(created_tasks, 1):
                with allure.step(f"Retrieve task {i}: {task['title']}"):
                    # Log retrieval request
                    allure.attach(
                        f"GET /tasks/{task['id']}\nHeaders: Accept: application/json",
                        f"Task {i} Retrieval Request",
                        allure.attachment_type.TEXT
                    )
                    
                    response = test_client.get(f"/tasks/{task['id']}")
                    
                    # Log retrieval response
                    allure.attach(
                        f"Status Code: {response.status_code}\nHeaders: {dict(response.headers)}\nBody: {response.text}",
                        f"Task {i} Retrieval Response",
                        allure.attachment_type.TEXT
                    )
                    
                    assert response.status_code == 200
                    retrieved_task = response.json()
                    assert retrieved_task["id"] == task["id"]
                    assert retrieved_task["title"] == task["title"]
                    assert retrieved_task["description"] == task["description"]
        
        allure.attach(str(created_tasks), "All Created Tasks", allure.attachment_type.JSON)
    
    @allure.title("Test Invalid Task ID Handling")
    @allure.description("Test how the API handles various invalid task ID formats")
    @allure.severity(allure.severity_level.MINOR)
    def test_invalid_task_id(self, test_client):
        """Test using invalid task IDs"""
        test_cases = [
            ("invalid_id", 422, "Non-numeric ID"),
            ("-1", 404, "Negative ID"),
            ("0", 404, "Zero ID")
        ]
        
        for task_id, expected_status, case_description in test_cases:
            with allure.step(f"Test {case_description}: ID={task_id}"):
                response = test_client.get(f"/tasks/{task_id}")
                assert response.status_code == expected_status

    @allure.title("CSV-Driven Task Creation Tests")
    @allure.description("Test task creation using data from CSV files")
    @allure.severity(allure.severity_level.CRITICAL)
    @pytest.mark.parametrize("test_data", get_task_test_data())
    def test_create_task_from_csv(self, test_client, test_data):
        """Test creating tasks using CSV data"""
        
        # Extract test data
        test_name = test_data.get('test_name', 'Unknown Test')
        title = test_data.get('title', '')
        description = test_data.get('description', '')
        expected_status = int(test_data.get('expected_status', 200))
        test_category = test_data.get('test_category', 'general')
        
        # Prepare task data (handle empty strings from CSV)
        task_data = {}
        if pd.notna(title) and str(title).strip():
            task_data['title'] = str(title)
        if pd.notna(description) and str(description).strip():
            task_data['description'] = str(description)
        
        with allure.step(f"Test: {test_name} (Category: {test_category})"):
            # Log test data details
            allure.attach(
                f"Test Name: {test_name}\nCategory: {test_category}\nTask Data: {task_data}\nExpected Status: {expected_status}",
                "CSV Test Data Details",
                allure.attachment_type.TEXT
            )
            
            # Log request details
            allure.attach(
                f"POST /tasks/\nHeaders: Content-Type: application/json\nBody: {task_data}",
                f"Request Details - {test_name}",
                allure.attachment_type.TEXT
            )
            
            response = test_client.post("/tasks/", json=task_data)
            
            # Log response details
            allure.attach(
                f"Status Code: {response.status_code}\nHeaders: {dict(response.headers)}\nBody: {response.text}",
                f"Response Details - {test_name}",
                allure.attachment_type.TEXT
            )
        
        with allure.step(f"Verify response status code is {expected_status}"):
            assert response.status_code == expected_status, f"Expected {expected_status}, got {response.status_code} for test: {test_name}"
        
        if expected_status == 200:
            with allure.step("Verify task was created successfully"):
                data = response.json()
                assert "id" in data
                assert data["title"] == task_data["title"]
                assert data["description"] == task_data["description"]
                
                # Attach created task data
                allure.attach(
                    str(data),
                    f"Created Task Data - {test_name}",
                    allure.attachment_type.JSON
                )

    @allure.title("CSV-Driven Invalid Task Tests")
    @allure.description("Test task creation validation using invalid data from CSV files")
    @allure.severity(allure.severity_level.NORMAL)
    @pytest.mark.parametrize("test_data", get_invalid_task_test_data())
    def test_create_invalid_task_from_csv(self, test_client, test_data):
        """Test creating tasks with invalid data using CSV"""
        
        # Extract test data
        test_name = test_data.get('test_name', 'Unknown Test')
        title = test_data.get('title', '')
        description = test_data.get('description', '')
        expected_status = int(test_data.get('expected_status', 422))
        test_category = test_data.get('test_category', 'invalid')
        missing_field = test_data.get('missing_field', 'unknown')
        
        # Prepare task data (handle empty strings and NaN from CSV)
        task_data = {}
        if pd.notna(title) and str(title).strip():
            task_data['title'] = str(title)
        if pd.notna(description) and str(description).strip():
            task_data['description'] = str(description)
        
        with allure.step(f"Test: {test_name} (Missing: {missing_field})"):
            # Log test data details
            allure.attach(
                f"Test Name: {test_name}\nCategory: {test_category}\nMissing Field: {missing_field}\nTask Data: {task_data}\nExpected Status: {expected_status}",
                "CSV Invalid Test Data Details",
                allure.attachment_type.TEXT
            )
            
            # Log request details
            allure.attach(
                f"POST /tasks/\nHeaders: Content-Type: application/json\nBody: {task_data}",
                f"Invalid Request Details - {test_name}",
                allure.attachment_type.TEXT
            )
            
            response = test_client.post("/tasks/", json=task_data)
            
            # Log response details
            allure.attach(
                f"Status Code: {response.status_code}\nHeaders: {dict(response.headers)}\nBody: {response.text}",
                f"Invalid Response Details - {test_name}",
                allure.attachment_type.TEXT
            )
        
        with allure.step(f"Verify validation error with status {expected_status}"):
            assert response.status_code == expected_status, f"Expected {expected_status}, got {response.status_code} for test: {test_name}"
            
            if expected_status == 422:
                # Verify it's a validation error
                response_data = response.json()
                assert "detail" in response_data, f"Expected validation error details for test: {test_name}"