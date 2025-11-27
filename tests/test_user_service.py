import pytest
import allure
import sys
import os
import pandas as pd
from pathlib import Path
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker

# Setup user service imports with isolated module loading
project_root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
user_service_path = os.path.join(project_root, "user-service")

# Use a more robust approach: temporarily add path and import as package with cleanup
def import_user_service():
    """Import user service components with proper package handling"""
    # Store original sys.path and modules
    original_path = sys.path.copy()
    original_modules = set(sys.modules.keys())
    
    try:
        # Add user service to path
        sys.path.insert(0, user_service_path)
        
        # Import the modules
        import importlib
        database_mod = importlib.import_module('app.database')
        models_mod = importlib.import_module('app.models') 
        schemas_mod = importlib.import_module('app.schemas')
        main_mod = importlib.import_module('app.main')
        
        # Extract what we need immediately
        components = {
            'app': main_mod.app,
            'get_db': database_mod.get_db,
            'Base': database_mod.Base,
            'models': models_mod,
            'schemas': schemas_mod
        }
        
        return components
        
    finally:
        # Clean up: remove user service modules from sys.modules to avoid conflicts
        current_modules = set(sys.modules.keys())
        new_modules = current_modules - original_modules
        for mod_name in new_modules:
            if mod_name.startswith('app.') or mod_name == 'app':
                sys.modules.pop(mod_name, None)
        
        # Restore original sys.path
        sys.path[:] = original_path

# Import user service components
user_components = import_user_service()
user_app = user_components['app']
user_get_db = user_components['get_db'] 
UserBase = user_components['Base']
user_models = user_components['models']
user_schemas = user_components['schemas']

# Components are now set above in the import_user_service() call

# CSV Data Loading Functions
def load_csv_test_data(csv_filename):
    """Load test data from CSV file"""
    csv_path = Path(__file__).parent / "data" / csv_filename
    if not csv_path.exists():
        raise FileNotFoundError(f"CSV file not found: {csv_path}")
    
    df = pd.read_csv(csv_path)
    # Convert DataFrame to list of dictionaries for pytest parameterization
    return [row.to_dict() for _, row in df.iterrows()]

def get_user_test_data():
    """Get valid user test data from CSV"""
    return load_csv_test_data("users_test_data.csv")

def get_invalid_user_test_data():
    """Get invalid user test data from CSV"""
    return load_csv_test_data("users_invalid_data.csv")

# Dynamic Test Data Generators
def generate_valid_user_data(username_suffix="", email_prefix="test"):
    """Generate valid user data dynamically"""
    import time
    timestamp = int(time.time() * 1000000)  # microsecond timestamp for uniqueness
    return {
        "username": f"testuser{username_suffix}_{timestamp}",
        "email": f"{email_prefix}_{timestamp}@example.com",
        "full_name": f"Test User {timestamp}"
    }

def generate_user_data_for_read():
    """Generate user data specifically for read tests"""
    import time
    timestamp = int(time.time() * 1000000)
    return {
        "username": f"readuser_{timestamp}",
        "email": f"read_{timestamp}@example.com",
        "full_name": f"Read User {timestamp}"
    }

def generate_multiple_users_data(count=3):
    """Generate multiple user data entries"""
    import time
    base_timestamp = int(time.time() * 1000000)
    return [
        {
            "username": f"user{i}_{base_timestamp}",
            "email": f"user{i}_{base_timestamp}@example.com",
            "full_name": f"User {i} {base_timestamp}"
        }
        for i in range(1, count + 1)
    ]

def generate_duplicate_username_data():
    """Generate data for duplicate username testing"""
    import time
    timestamp = int(time.time() * 1000000)
    base_username = f"duplicateuser_{timestamp}"
    return [
        {
            "username": base_username,
            "email": f"user1_{timestamp}@example.com",
            "full_name": f"First User {timestamp}"
        },
        {
            "username": base_username,  # Same username
            "email": f"user2_{timestamp}@example.com",  # Different email
            "full_name": f"Second User {timestamp}"
        }
    ]

# Test database URL
TEST_DATABASE_URL = "sqlite:///./test_users.db"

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
    """Create a test client for the user service"""
    # Create test database tables
    UserBase.metadata.create_all(bind=test_engine)
    
    # Override the database dependency
    user_app.dependency_overrides[user_get_db] = override_get_db
    
    # Create test client
    client = TestClient(user_app)
    yield client
    
    # Cleanup
    user_app.dependency_overrides.clear()


@pytest.fixture(autouse=True)
def cleanup_db():
    """Clean up database before each test"""
    yield
    # Clean up database after each test
    UserBase.metadata.drop_all(bind=test_engine)
    UserBase.metadata.create_all(bind=test_engine)


@allure.epic("FastAPI Microservices")
@allure.feature("User Service")
@allure.story("User CRUD Operations")
class TestUserService:
    """Test cases for the User Service API"""
    
    @allure.title("Test User Service Root Endpoint")
    @allure.description("Verify that the user service root endpoint returns welcome message")
    @allure.severity(allure.severity_level.CRITICAL)
    def test_read_root(self, test_client):
        """Test the root endpoint"""
        with allure.step("Send GET request to root endpoint"):
            response = test_client.get("/")
        
        with allure.step("Verify response status code is 200"):
            assert response.status_code == 200
        
        with allure.step("Verify response contains welcome message"):
            assert response.json() == {"message": "Welcome to the User Service"}
    
    @allure.title("Create New User Successfully")
    @allure.description("Test creating a new user with valid data")
    @allure.severity(allure.severity_level.CRITICAL)
    def test_create_user(self, test_client):
        """Test creating a new user"""
        user_data = generate_valid_user_data()
        
        with allure.step(f"Send POST request to create user: {user_data['username']}"):
            # Log request details
            allure.attach(
                f"POST /users/\nHeaders: Content-Type: application/json\nBody: {user_data}",
                "Request Details",
                allure.attachment_type.TEXT
            )
            response = test_client.post("/users/", json=user_data)
            
            # Log response details
            allure.attach(
                f"Status Code: {response.status_code}\nHeaders: {dict(response.headers)}\nBody: {response.text}",
                "Response Details",
                allure.attachment_type.TEXT
            )
        
        with allure.step("Verify response status code is 200"):
            assert response.status_code == 200
        
        with allure.step("Verify user data in response"):
            data = response.json()
            assert data["username"] == user_data["username"]
            assert data["email"] == user_data["email"]
            assert data["full_name"] == user_data["full_name"]
            assert "id" in data
            assert data["id"] is not None
        
        allure.attach(str(data), "Created User Data", allure.attachment_type.JSON)
    
    @allure.title("Validate User Creation with Missing Fields")
    @allure.description("Test that user creation fails when required fields are missing")
    @allure.severity(allure.severity_level.NORMAL)
    def test_create_user_missing_fields(self, test_client):
        """Test creating a user with missing required fields"""
        # Generate base data dynamically
        base_user = generate_valid_user_data()
        
        test_cases = [
            ({"username": base_user["username"], "full_name": base_user["full_name"]}, "Missing email"),
            ({"email": base_user["email"], "full_name": base_user["full_name"]}, "Missing username"),
            ({"username": base_user["username"], "email": base_user["email"]}, "Missing full_name"),
            ({}, "Empty request")
        ]
        
        for user_data, case_description in test_cases:
            with allure.step(f"Test case: {case_description}"):
                response = test_client.post("/users/", json=user_data)
                assert response.status_code == 422, f"Failed for {case_description}"
    
    @allure.title("Retrieve User by ID")
    @allure.description("Test reading a user by their ID")
    @allure.severity(allure.severity_level.CRITICAL)
    def test_read_user(self, test_client):
        """Test reading a user by ID"""
        # Generate user data dynamically
        user_data = generate_user_data_for_read()
        
        with allure.step("Create a user to read"):
            create_response = test_client.post("/users/", json=user_data)
            assert create_response.status_code == 200
            created_user = create_response.json()
            user_id = created_user["id"]
            
            # Log user creation
            allure.attach(
                f"Created user with ID: {user_id}\nUser data: {created_user}",
                "User Creation Log",
                allure.attachment_type.TEXT
            )
        
        with allure.step(f"Read user with ID: {user_id}"):
            # Log request details
            allure.attach(
                f"GET /users/{user_id}\nHeaders: Accept: application/json",
                "Read Request Details",
                allure.attachment_type.TEXT
            )
            response = test_client.get(f"/users/{user_id}")
            
            # Log response details
            allure.attach(
                f"Status Code: {response.status_code}\nHeaders: {dict(response.headers)}\nBody: {response.text}",
                "Read Response Details",
                allure.attachment_type.TEXT
            )
        
        with allure.step("Verify response status code is 200"):
            assert response.status_code == 200
        
        with allure.step("Verify user data matches"):
            data = response.json()
            assert data["id"] == user_id
            assert data["username"] == user_data["username"]
            assert data["email"] == user_data["email"]
            assert data["full_name"] == user_data["full_name"]
        
        allure.attach(str(data), "Retrieved User Data", allure.attachment_type.JSON)
    
    @allure.title("Handle Non-existent User Request")
    @allure.description("Test that requesting a non-existent user returns 404")
    @allure.severity(allure.severity_level.NORMAL)
    def test_read_nonexistent_user(self, test_client):
        """Test reading a user that doesn't exist"""
        with allure.step("Request non-existent user with ID 999"):
            response = test_client.get("/users/999")
        
        with allure.step("Verify response status code is 404"):
            assert response.status_code == 404
        
        with allure.step("Verify error message"):
            assert response.json() == {"detail": "User not found"}
    
    @allure.title("Create Multiple Users")
    @allure.description("Test creating multiple users and verify they have unique IDs")
    @allure.severity(allure.severity_level.NORMAL)
    def test_create_multiple_users(self, test_client):
        """Test creating multiple users"""
        # Generate multiple users data dynamically
        users_data = generate_multiple_users_data(3)
        
        created_users = []
        with allure.step("Create multiple users"):
            for i, user_data in enumerate(users_data, 1):
                with allure.step(f"Create user {i}: {user_data['username']}"):
                    # Log request details
                    allure.attach(
                        f"POST /users/\nHeaders: Content-Type: application/json\nBody: {user_data}",
                        f"User {i} Creation Request",
                        allure.attachment_type.TEXT
                    )
                    
                    response = test_client.post("/users/", json=user_data)
                    
                    # Log response details
                    allure.attach(
                        f"Status Code: {response.status_code}\nHeaders: {dict(response.headers)}\nBody: {response.text}",
                        f"User {i} Creation Response",
                        allure.attachment_type.TEXT
                    )
                    
                    assert response.status_code == 200
                    created_user = response.json()
                    created_users.append(created_user)
                    
                    # Log created user
                    allure.attach(
                        str(created_user),
                        f"Created User {i} Data",
                        allure.attachment_type.JSON
                    )
        
        with allure.step("Verify all users have unique IDs"):
            user_ids = [user["id"] for user in created_users]
            assert len(set(user_ids)) == len(user_ids)
            
            allure.attach(
                f"User IDs: {user_ids}\nUnique IDs: {len(set(user_ids))}\nTotal users: {len(user_ids)}",
                "User ID Uniqueness Check",
                allure.attachment_type.TEXT
            )
        
        with allure.step("Verify all users can be retrieved"):
            for i, user in enumerate(created_users, 1):
                with allure.step(f"Retrieve user {i}: {user['username']}"):
                    # Log retrieval request
                    allure.attach(
                        f"GET /users/{user['id']}\nHeaders: Accept: application/json",
                        f"User {i} Retrieval Request",
                        allure.attachment_type.TEXT
                    )
                    
                    response = test_client.get(f"/users/{user['id']}")
                    
                    # Log retrieval response
                    allure.attach(
                        f"Status Code: {response.status_code}\nHeaders: {dict(response.headers)}\nBody: {response.text}",
                        f"User {i} Retrieval Response",
                        allure.attachment_type.TEXT
                    )
                    
                    assert response.status_code == 200
                    retrieved_user = response.json()
                    assert retrieved_user["id"] == user["id"]
                    assert retrieved_user["username"] == user["username"]
                    assert retrieved_user["email"] == user["email"]
                    assert retrieved_user["full_name"] == user["full_name"]
        
        allure.attach(str(created_users), "All Created Users", allure.attachment_type.JSON)
    
    @allure.title("Test Duplicate Username Handling")
    @allure.description("Test that creating users with duplicate usernames is handled properly")
    @allure.severity(allure.severity_level.NORMAL)
    def test_duplicate_username(self, test_client):
        """Test creating users with duplicate usernames"""
        # Generate dynamic test data for duplicate username scenario
        user_data_list = generate_duplicate_username_data()
        user_data = user_data_list[0]
        user_data2 = user_data_list[1]
        
        with allure.step("Create first user"):
            response1 = test_client.post("/users/", json=user_data)
            assert response1.status_code == 200
        
        with allure.step("Attempt to create user with same username but different email"):
            response2 = test_client.post("/users/", json=user_data2)
            # This should succeed as we're not enforcing unique usernames in our simple model
            assert response2.status_code == 200
    
    @allure.title("Test Invalid User ID Handling")
    @allure.description("Test how the API handles various invalid user ID formats")
    @allure.severity(allure.severity_level.MINOR)
    def test_invalid_user_id(self, test_client):
        """Test using invalid user IDs"""
        test_cases = [
            ("invalid_id", 422, "Non-numeric ID"),
            ("-1", 404, "Negative ID"),
            ("0", 404, "Zero ID")
        ]
        
        for user_id, expected_status, case_description in test_cases:
            with allure.step(f"Test {case_description}: ID={user_id}"):
                response = test_client.get(f"/users/{user_id}")
                assert response.status_code == expected_status
    
    @allure.title("Test Email Format Validation")
    @allure.description("Test that email format validation works correctly")
    @allure.severity(allure.severity_level.NORMAL)
    def test_email_validation(self, test_client):
        """Test email format validation"""
        test_cases = [
            ("plaintext", "Invalid email without @"),
            ("user@", "Incomplete email domain"),
            ("@domain.com", "Missing username part"),
            ("user.domain.com", "Missing @ symbol")
        ]
        
        # Generate base user data dynamically
        base_user = generate_valid_user_data()
        
        for invalid_email, case_description in test_cases:
            with allure.step(f"Test {case_description}: {invalid_email}"):
                user_data = {
                    "username": base_user["username"],
                    "email": invalid_email,
                    "full_name": base_user["full_name"]
                }
                response = test_client.post("/users/", json=user_data)
                assert response.status_code == 422, f"Should reject {case_description}"

    @allure.title("CSV-Driven User Creation Tests")
    @allure.description("Test user creation using data from CSV files")
    @allure.severity(allure.severity_level.CRITICAL)
    @pytest.mark.parametrize("test_data", get_user_test_data())
    def test_create_user_from_csv(self, test_client, test_data):
        """Test creating users using CSV data"""
        
        # Extract test data
        test_name = test_data.get('test_name', 'Unknown Test')
        username = test_data.get('username', '')
        email = test_data.get('email', '')
        full_name = test_data.get('full_name', '')
        expected_status = int(test_data.get('expected_status', 200))
        test_category = test_data.get('test_category', 'general')
        
        # Prepare user data (handle empty strings from CSV)
        user_data = {}
        if pd.notna(username) and str(username).strip():
            user_data['username'] = str(username)
        if pd.notna(email) and str(email).strip():
            user_data['email'] = str(email)
        if pd.notna(full_name) and str(full_name).strip():
            user_data['full_name'] = str(full_name)
        
        with allure.step(f"Test: {test_name} (Category: {test_category})"):
            # Log test data details
            allure.attach(
                f"Test Name: {test_name}\nCategory: {test_category}\nUser Data: {user_data}\nExpected Status: {expected_status}",
                "CSV Test Data Details",
                allure.attachment_type.TEXT
            )
            
            # Log request details
            allure.attach(
                f"POST /users/\nHeaders: Content-Type: application/json\nBody: {user_data}",
                f"Request Details - {test_name}",
                allure.attachment_type.TEXT
            )
            
            response = test_client.post("/users/", json=user_data)
            
            # Log response details
            allure.attach(
                f"Status Code: {response.status_code}\nHeaders: {dict(response.headers)}\nBody: {response.text}",
                f"Response Details - {test_name}",
                allure.attachment_type.TEXT
            )
        
        with allure.step(f"Verify response status code is {expected_status}"):
            assert response.status_code == expected_status, f"Expected {expected_status}, got {response.status_code} for test: {test_name}"
        
        if expected_status == 200:
            with allure.step("Verify user was created successfully"):
                data = response.json()
                assert "id" in data
                assert data["username"] == user_data["username"]
                assert data["email"] == user_data["email"]
                assert data["full_name"] == user_data["full_name"]
                
                # Attach created user data
                allure.attach(
                    str(data),
                    f"Created User Data - {test_name}",
                    allure.attachment_type.JSON
                )

    @allure.title("CSV-Driven Invalid User Tests")
    @allure.description("Test user creation validation using invalid data from CSV files")
    @allure.severity(allure.severity_level.NORMAL)
    @pytest.mark.parametrize("test_data", get_invalid_user_test_data())
    def test_create_invalid_user_from_csv(self, test_client, test_data):
        """Test creating users with invalid data using CSV"""
        
        # Extract test data
        test_name = test_data.get('test_name', 'Unknown Test')
        username = test_data.get('username', '')
        email = test_data.get('email', '')
        full_name = test_data.get('full_name', '')
        expected_status = int(test_data.get('expected_status', 422))
        test_category = test_data.get('test_category', 'invalid')
        missing_field = test_data.get('missing_field', 'unknown')
        
        # Prepare user data (handle empty strings and NaN from CSV)
        user_data = {}
        if pd.notna(username) and str(username).strip():
            user_data['username'] = str(username)
        if pd.notna(email) and str(email).strip():
            user_data['email'] = str(email)
        if pd.notna(full_name) and str(full_name).strip():
            user_data['full_name'] = str(full_name)
        
        with allure.step(f"Test: {test_name} (Missing: {missing_field})"):
            # Log test data details
            allure.attach(
                f"Test Name: {test_name}\nCategory: {test_category}\nMissing Field: {missing_field}\nUser Data: {user_data}\nExpected Status: {expected_status}",
                "CSV Invalid Test Data Details",
                allure.attachment_type.TEXT
            )
            
            # Log request details
            allure.attach(
                f"POST /users/\nHeaders: Content-Type: application/json\nBody: {user_data}",
                f"Invalid Request Details - {test_name}",
                allure.attachment_type.TEXT
            )
            
            response = test_client.post("/users/", json=user_data)
            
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