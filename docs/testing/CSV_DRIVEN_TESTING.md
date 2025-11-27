# CSV-Driven Testing Implementation

## Overview

This project now includes comprehensive CSV-driven testing functionality, allowing tests to read input data from external CSV files. This makes tests more maintainable, data-driven, and easier to extend with new test scenarios.

## 🚀 Features

### Data-Driven Testing
- **External Test Data**: Test scenarios defined in CSV files
- **Parameterized Tests**: Automatic test generation from CSV data
- **Enhanced Maintainability**: Easy to add new test cases without code changes
- **Comprehensive Coverage**: Both valid and invalid data scenarios

### CSV Test Data Structure

#### Task Service Test Data
**Location**: `tests/data/tasks_test_data.csv`
- 10 test scenarios for valid task creation
- Various categories: valid, special_chars, edge_case, minimal, urgent, research
- Fields: test_name, title, description, expected_status, test_category

**Location**: `tests/data/tasks_invalid_data.csv`
- 5 test scenarios for invalid task creation
- Validation testing: missing fields, empty strings
- Fields: test_name, title, description, expected_status, test_category, missing_field

#### User Service Test Data
**Location**: `tests/data/users_test_data.csv`
- 10 test scenarios for valid user creation
- Various categories: valid, special_chars, edge_case, minimal, international, tech
- Fields: test_name, username, email, full_name, expected_status, test_category

**Location**: `tests/data/users_invalid_data.csv`
- 7 test scenarios for invalid user creation
- Validation testing: missing fields, invalid email formats
- Fields: test_name, username, email, full_name, expected_status, test_category, missing_field

## 📊 Test Results Summary

### Current Test Coverage
- **Total CSV-driven tests**: 32 test cases
- **Task Service**: 15 parameterized tests (10 valid + 5 invalid)
- **User Service**: 17 parameterized tests (10 valid + 7 invalid)
- **All tests passing**: ✅ 100% success rate

### Test Categories

#### Valid Data Tests
- **Basic CRUD operations**: Standard create/read scenarios
- **Edge cases**: Long titles, special characters, minimal data
- **International data**: Unicode characters, international names
- **Special scenarios**: Technical usernames, emoji support

#### Invalid Data Tests
- **Missing field validation**: title, description, username, email, full_name
- **Empty string handling**: Spaces-only strings, null values
- **Email format validation**: Invalid email formats
- **Multiple field validation**: Complex validation scenarios

## 🔧 Implementation Details

### Dependencies Added
```bash
pandas==2.3.3          # CSV data processing
pytest-csv==3.0.0      # Enhanced CSV testing support
```

### CSV Loading Functions
```python
def load_csv_test_data(csv_filename):
    """Load test data from CSV file"""
    csv_path = Path(__file__).parent / "data" / csv_filename
    df = pd.read_csv(csv_path)
    return [row.to_dict() for _, row in df.iterrows()]

def get_task_test_data():
    """Get valid task test data from CSV"""
    return load_csv_test_data("tasks_test_data.csv")

def get_invalid_task_test_data():
    """Get invalid task test data from CSV"""
    return load_csv_test_data("tasks_invalid_data.csv")
```

### Parameterized Test Structure
```python
@pytest.mark.parametrize("test_data", get_task_test_data())
def test_create_task_from_csv(self, test_client, test_data):
    """Test creating tasks using CSV data"""
    
    # Extract test data
    test_name = test_data.get('test_name', 'Unknown Test')
    title = test_data.get('title', '')
    description = test_data.get('description', '')
    expected_status = int(test_data.get('expected_status', 200))
    test_category = test_data.get('test_category', 'general')
    
    # Test execution with enhanced logging...
```

## 📈 Enhanced Allure Reporting

### CSV Test Integration
All CSV-driven tests include:
- **Test Data Details**: Complete CSV row information
- **Request/Response Logging**: Detailed HTTP interaction logs
- **Category Tracking**: Test scenario categorization
- **JSON Attachments**: Structured data for inspection

### Sample CSV Test Data

#### Valid Task Data Example
```csv
test_name,title,description,expected_status,test_category
create_valid_task_1,Learn Python,Complete Python tutorial and exercises,200,valid
create_special_chars,Task with émojis 🚀,Description with special chars: @#$%,200,special_chars
create_urgent_task,Fix production bug,Critical bug in payment system needs immediate attention,200,urgent
```

#### Invalid User Data Example
```csv
test_name,username,email,full_name,expected_status,test_category,missing_field
missing_username,,valid@email.com,Valid Name,422,invalid,username
invalid_email_format,validuser,invalid-email,Valid Name,422,invalid,email_format
empty_username_spaces,"   ",valid@email.com,Valid Name,422,invalid,username
```

## 🎯 Benefits

### 1. **Maintainability**
- Add new test cases by editing CSV files
- No code changes required for new scenarios
- Easy bulk test data updates

### 2. **Readability**
- Clear test scenario descriptions in CSV
- Organized by categories and test types
- Self-documenting test data

### 3. **Scalability**
- Easy to add hundreds of test scenarios
- Automated test generation from data
- Consistent test structure across services

### 4. **Team Collaboration**
- Non-developers can contribute test scenarios
- CSV format is universally readable
- Version control friendly

### 5. **Comprehensive Coverage**
- Edge cases easily added to CSV
- Both positive and negative test scenarios
- International and special character support

## 🚀 Running CSV-Driven Tests

### Run All CSV Tests
```bash
./run_tests.sh --allure
```

### Run Specific CSV Test Sets
```bash
# Task service CSV tests only
.venv/bin/pytest tests/test_task_service.py::TestTaskService::test_create_task_from_csv -v

# User service invalid data tests only
.venv/bin/pytest tests/test_user_service.py::TestUserService::test_create_invalid_user_from_csv -v
```

### View Detailed Results
The Allure reports now include:
- Individual test results for each CSV row
- Detailed request/response logs
- Category-based test organization
- JSON attachments for data inspection

## 📝 Adding New Test Scenarios

### 1. Edit CSV Files
Add new rows to existing CSV files in `tests/data/`:
- `tasks_test_data.csv` - Valid task scenarios
- `tasks_invalid_data.csv` - Invalid task scenarios
- `users_test_data.csv` - Valid user scenarios
- `users_invalid_data.csv` - Invalid user scenarios

### 2. Run Tests
```bash
./run_tests.sh --allure
```

New test cases will be automatically generated and executed!

## 🔍 CSV Data Validation

The implementation includes:
- **Pandas NaN handling**: Proper handling of empty CSV cells
- **Data type conversion**: Automatic string/int conversion
- **Error handling**: FileNotFoundError for missing CSV files
- **Field validation**: Robust handling of missing or malformed data

This CSV-driven testing approach provides a powerful, maintainable, and scalable foundation for comprehensive API testing across both microservices.