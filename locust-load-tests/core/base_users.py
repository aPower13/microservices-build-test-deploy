"""
Base user classes for Locust load tests with configurable think time.
"""

import time
import random
from typing import Optional, Dict, Any
from locust import HttpUser, between
from core.config import get_config


class BaseUser(HttpUser):
    """Base user class with configurable think time and common functionality"""
    
    abstract = True  # Prevent this class from being used directly by Locust
    host = "http://localhost:8000"  # Default host
    
    # Use a static wait_time that works with Locust's architecture
    wait_time = between(0.1, 0.3)  # Short wait time, actual think time handled by think() method
    
    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self.config = get_config()
        self.session_data = {}
    
    def think(self, duration: Optional[float] = None):
        """
        Configurable think time between requests.
        
        Args:
            duration: Optional override for think time duration.
                     If None, uses configured think time.
        """
        if duration is None:
            duration = self.config.think_time
        
        if duration > 0:
            if self.config.debug_mode:
                print(f"💭 Thinking for {duration:.2f}s...")
            time.sleep(duration)
    
    def on_start(self):
        """Initialize user session"""
        if self.config.verbose_logging:
            print(f"🚀 Starting user session with think time: {self.config.think_time}s")
        self.session_data = {
            'start_time': time.time(),
            'request_count': 0,
            'error_count': 0
        }
    
    def on_stop(self):
        """Cleanup user session"""
        if self.config.verbose_logging:
            session_duration = time.time() - self.session_data.get('start_time', 0)
            print(f"🏁 User session ended. Duration: {session_duration:.2f}s, "
                  f"Requests: {self.session_data.get('request_count', 0)}, "
                  f"Errors: {self.session_data.get('error_count', 0)}")
    
    def make_request(self, method: str, endpoint: str, service_url: str, 
                    name: Optional[str] = None, **kwargs) -> Any:
        """
        Make HTTP request with automatic think time and error handling.
        
        Args:
            method: HTTP method (GET, POST, etc.)
            endpoint: API endpoint path
            service_url: Base service URL
            name: Optional name for the request (for Locust stats)
            **kwargs: Additional arguments for the request
            
        Returns:
            Response object or None if error occurred
        """
        url = f"{service_url}{endpoint}"
        request_name = name or f"{method.upper()} {endpoint}"
        
        try:
            self.session_data['request_count'] = self.session_data.get('request_count', 0) + 1
            
            if self.config.debug_mode:
                print(f"📡 {method.upper()} {url}")
            
            # Make the request
            response = getattr(self.client, method.lower())(url, name=request_name, **kwargs)
            
            # Think time after request
            self.think()
            
            return response
            
        except Exception as e:
            self.session_data['error_count'] = self.session_data.get('error_count', 0) + 1
            if self.config.verbose_logging:
                print(f"❌ Request error: {e}")
            return None
    
    def get_request(self, endpoint: str, service_url: str, **kwargs) -> Any:
        """Convenience method for GET requests"""
        return self.make_request('GET', endpoint, service_url, **kwargs)
    
    def post_request(self, endpoint: str, service_url: str, json_data: Dict = None, **kwargs) -> Any:
        """Convenience method for POST requests"""
        if json_data:
            kwargs['json'] = json_data
        return self.make_request('POST', endpoint, service_url, **kwargs)


class TaskServiceUser(BaseUser):
    """Base user class for Task Service interactions"""
    
    abstract = True
    
    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self.task_service_url = self.config.task_service_url
        self.task_ids = []
    
    def get_tasks(self, **kwargs):
        """Get all tasks from Task Service"""
        response = self.get_request('/tasks/', self.task_service_url, **kwargs)
        if response and response.status_code == 200:
            try:
                tasks = response.json()
                if isinstance(tasks, list):
                    # Store task IDs for future operations
                    self.task_ids = [task.get('id') for task in tasks[:10] if task.get('id')]
                return tasks
            except Exception as e:
                if self.config.verbose_logging:
                    print(f"⚠️ Error parsing tasks response: {e}")
        return []
    
    def create_task(self, task_data: Dict, **kwargs):
        """Create a new task"""
        response = self.post_request('/tasks/', self.task_service_url, json_data=task_data, **kwargs)
        if response and response.status_code == 200:
            try:
                created_task = response.json()
                if created_task.get('id'):
                    self.task_ids.append(created_task['id'])
                return created_task
            except Exception as e:
                if self.config.verbose_logging:
                    print(f"⚠️ Error parsing create task response: {e}")
        return None
    
    def get_task_by_id(self, task_id: int, **kwargs):
        """Get a specific task by ID"""
        return self.get_request(f'/tasks/{task_id}', self.task_service_url, **kwargs)
    
    def generate_task_data(self) -> Dict:
        """Generate realistic task data for testing"""
        return {
            "title": f"Load Test Task {random.randint(1000, 9999)}",
            "description": f"Task created during load test at {time.time()}",
            "status": random.choice(["pending", "in_progress", "completed"]),
            "priority": random.choice(["low", "medium", "high"])
        }


class UserServiceUser(BaseUser):
    """Base user class for User Service interactions"""
    
    abstract = True
    
    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self.user_service_url = self.config.user_service_url
        self.user_ids = []
    
    def get_users(self, **kwargs):
        """Get all users from User Service"""
        response = self.get_request('/users/', self.user_service_url, **kwargs)
        if response and response.status_code == 200:
            try:
                users = response.json()
                if isinstance(users, list):
                    # Store user IDs for future operations
                    self.user_ids = [user.get('id') for user in users[:10] if user.get('id')]
                return users
            except Exception as e:
                if self.config.verbose_logging:
                    print(f"⚠️ Error parsing users response: {e}")
        return []
    
    def create_user(self, user_data: Dict, **kwargs):
        """Create a new user"""
        response = self.post_request('/users/', self.user_service_url, json_data=user_data, **kwargs)
        if response and response.status_code == 200:
            try:
                created_user = response.json()
                if created_user.get('id'):
                    self.user_ids.append(created_user['id'])
                return created_user
            except Exception as e:
                if self.config.verbose_logging:
                    print(f"⚠️ Error parsing create user response: {e}")
        return None
    
    def get_user_by_id(self, user_id: int, **kwargs):
        """Get a specific user by ID"""
        return self.get_request(f'/users/{user_id}', self.user_service_url, **kwargs)
    
    def generate_user_data(self) -> Dict:
        """Generate realistic user data for testing"""
        user_id = random.randint(10000, 99999)
        return {
            "name": f"LoadTest User {user_id}",
            "email": f"loadtest{user_id}@example.com",
            "age": random.randint(18, 65),
            "role": random.choice(["user", "admin", "viewer"])
        }


class MultiServiceUser(BaseUser):
    """User class that interacts with both Task and User services"""
    
    abstract = True
    
    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self.task_service_url = self.config.task_service_url
        self.user_service_url = self.config.user_service_url
        self.task_ids = []
        self.user_ids = []
    
    # Task Service methods
    def get_tasks(self, **kwargs):
        """Get all tasks"""
        response = self.get_request('/tasks/', self.task_service_url, **kwargs)
        if response and response.status_code == 200:
            try:
                tasks = response.json()
                if isinstance(tasks, list):
                    self.task_ids = [task.get('id') for task in tasks[:10] if task.get('id')]
                return tasks
            except Exception:
                pass
        return []
    
    def create_task(self, task_data: Dict = None, **kwargs):
        """Create a new task"""
        if task_data is None:
            task_data = self.generate_task_data()
        
        response = self.post_request('/tasks/', self.task_service_url, json_data=task_data, **kwargs)
        if response and response.status_code == 200:
            try:
                created_task = response.json()
                if created_task.get('id'):
                    self.task_ids.append(created_task['id'])
                return created_task
            except Exception:
                pass
        return None
    
    # User Service methods  
    def get_users(self, **kwargs):
        """Get all users"""
        response = self.get_request('/users/', self.user_service_url, **kwargs)
        if response and response.status_code == 200:
            try:
                users = response.json()
                if isinstance(users, list):
                    self.user_ids = [user.get('id') for user in users[:10] if user.get('id')]
                return users
            except Exception:
                pass
        return []
    
    def create_user(self, user_data: Dict = None, **kwargs):
        """Create a new user"""
        if user_data is None:
            user_data = self.generate_user_data()
        
        response = self.post_request('/users/', self.user_service_url, json_data=user_data, **kwargs)
        if response and response.status_code == 200:
            try:
                created_user = response.json()
                if created_user.get('id'):
                    self.user_ids.append(created_user['id'])
                return created_user
            except Exception:
                pass
        return None
    
    # Data generation methods
    def generate_task_data(self) -> Dict:
        """Generate realistic task data"""
        return {
            "title": f"Task {random.randint(1000, 9999)}",
            "description": f"Load test task created at {time.time()}",
            "status": random.choice(["pending", "in_progress"]),
            "priority": random.choice(["medium", "high"])
        }
    
    def generate_user_data(self) -> Dict:
        """Generate realistic user data"""
        user_id = random.randint(10000, 99999)
        return {
            "name": f"User {user_id}",
            "email": f"user{user_id}@test.com",
            "age": random.randint(20, 60),
            "role": random.choice(["user", "viewer"])
        }