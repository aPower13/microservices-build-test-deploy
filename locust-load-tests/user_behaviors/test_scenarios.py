"""
Specific user behavior patterns for different testing scenarios.
"""

from core.base_users import TaskServiceUser, UserServiceUser, MultiServiceUser
from locust import task, between
import random
import json


class SpikeTestUser(MultiServiceUser):
    """
    User behavior optimized for spike testing - mixed critical operations
    """
    
    # More aggressive wait times for spike testing
    wait_time = between(0.5, 2.0)
    weight = 3
    
    @task(4)
    def create_user_spike(self):
        """Heavy user creation during spikes"""
        user_data = {
            "name": f"spike_user_{random.randint(1000, 9999)}",
            "email": f"spike_{random.randint(1000, 9999)}@test.com",
            "age": random.randint(18, 65)
        }
        response = self.create_user(user_data)
        
        # Chain operations during spike
        if response and hasattr(response, 'status_code') and response.status_code == 201:
            user_data_resp = response.json()
            if user_data_resp and isinstance(user_data_resp, dict):
                user_id = user_data_resp.get("id")
                if user_id:
                    self.get_user(user_id)
                    self.think()
                    
                    # Quick task creation
                    task_data = {
                        "title": f"Spike Task {random.randint(1, 1000)}",
                        "description": "Created during spike test",
                        "user_id": user_id
                    }
                    self.create_task(task_data)
    
    @task(3)
    def heavy_user_operations(self):
        """Intensive user operations"""
        # Get multiple users rapidly
        for _ in range(3):
            self.get_users()
            self.think()
    
    @task(2)
    def bulk_task_operations(self):
        """Bulk task operations"""
        # Create multiple tasks quickly
        for i in range(2):
            task_data = {
                "title": f"Bulk Task {i}",
                "description": f"Bulk operation task {i}",
                "user_id": random.randint(1, 100)
            }
            self.create_task(task_data)
            self.think()


class ThroughputTestUser(MultiServiceUser):
    """
    User behavior for sustained throughput testing - consistent load
    """
    
    wait_time = between(1.0, 3.0)
    weight = 2
    
    @task(3)
    def steady_user_workflow(self):
        """Consistent user workflow"""
        # Read operations (majority of traffic)
        self.get_users()
        self.think()
        
        # Occasional writes
        if random.random() < 0.3:
            user_data = {
                "name": f"throughput_user_{random.randint(1, 1000)}",
                "email": f"throughput_{random.randint(1, 1000)}@test.com",
                "age": random.randint(20, 50)
            }
            self.create_user(user_data)
    
    @task(2)
    def steady_task_workflow(self):
        """Consistent task operations"""
        self.get_tasks()
        self.think()
        
        # Create task occasionally
        if random.random() < 0.4:
            task_data = {
                "title": f"Steady Task {random.randint(1, 500)}",
                "description": "Throughput test task",
                "user_id": random.randint(1, 50)
            }
            self.create_task(task_data)
    
    @task(1)
    def health_monitoring(self):
        """Regular health checks"""
        # Simple health check via GET /users/
        self.get_users()
        self.think()
        # Simple health check via GET /tasks/
        self.get_tasks()


class RealisticUserBehavior(MultiServiceUser):
    """
    Realistic user behavior simulating actual application usage
    """
    
    wait_time = between(2.0, 8.0)  # More realistic think time
    weight = 1
    host = "http://localhost:8002"  # Default to User service for this scenario
    
    def on_start(self):
        """Initialize user session"""
        super().on_start()
        self.user_id = None
        self.created_tasks = []
    
    @task(5)
    def browse_users(self):
        """Browse and view users (most common action)"""
        self.get_users()
        self.think()
        
        # Browse and think about the user list (realistic behavior)
        if random.random() < 0.6:
            self.think()  # User thinks about the data they just saw
    
    @task(3)
    def browse_tasks(self):
        """Browse tasks"""
        self.get_tasks()
        self.think()
        
        # Browse and think about the task list (realistic behavior)
        if random.random() < 0.4:
            self.think()  # User thinks about the tasks they just saw
    
    @task(1)
    def create_user_journey(self):
        """Complete user creation journey"""
        # Create user
        user_data = {
            "name": f"realistic_user_{random.randint(1, 10000)}",
            "email": f"user_{random.randint(1, 10000)}@example.com",
            "age": random.randint(18, 70)
        }
        
        response = self.create_user(user_data)
        self.think()
        
        if response and hasattr(response, 'status_code') and response.status_code == 201:
            user_data_resp = response.json()
            if user_data_resp and isinstance(user_data_resp, dict):
                self.user_id = user_data_resp.get("id")
                
                # User might create tasks after registering
                if random.random() < 0.7:
                    self.think()  # User thinks about what task to create
                    
                    task_data = {
                        "title": f"My Task {random.randint(1, 100)}",
                        "description": "Task created by realistic user",
                        "user_id": self.user_id
                    }
                    
                    task_response = self.create_task(task_data)
                    if task_response and hasattr(task_response, 'status_code') and task_response.status_code == 201:
                        task_data_resp = task_response.json()
                        if task_data_resp and isinstance(task_data_resp, dict):
                            task_id = task_data_resp.get("id")
                            if task_id:
                                self.created_tasks.append(task_id)
    
    @task(1)
    def manage_tasks(self):
        """Manage existing tasks"""
        if self.created_tasks:
            task_id = random.choice(self.created_tasks)
            
            # View task details
            self.get_task(task_id)
            self.think()
            
            # Sometimes update task (future enhancement)
            # self.update_task(task_id, updated_data)


class DataIntensiveUser(MultiServiceUser):
    """
    User that creates large amounts of data for stress testing
    """
    
    wait_time = between(0.5, 1.5)
    weight = 1
    
    @task(2)
    def create_bulk_users(self):
        """Create users with large data"""
        for i in range(5):
            user_data = {
                "name": f"bulk_user_{random.randint(10000, 99999)}_{i}",
                "email": f"bulk_{random.randint(10000, 99999)}_{i}@bigcorp.com",
                "age": random.randint(18, 80),
                # Add extra fields if your schema supports them
                "metadata": {
                    "created_by": "data_intensive_test",
                    "batch_id": random.randint(1000, 9999),
                    "test_iteration": i
                }
            }
            self.create_user(user_data)
            self.think()
    
    @task(2)
    def create_bulk_tasks(self):
        """Create tasks with detailed descriptions"""
        for i in range(3):
            task_data = {
                "title": f"Data Intensive Task {random.randint(1000, 9999)}",
                "description": " ".join([
                    "This is a very detailed task description that contains",
                    "a lot of text to simulate real-world scenarios where",
                    "users might create tasks with extensive descriptions,",
                    "multiple paragraphs, and detailed requirements that",
                    "could stress test the database and API endpoints",
                    f"with substantial payload sizes. Task iteration: {i}",
                    f"Random data: {random.randint(100000, 999999)}"
                ]),
                "user_id": random.randint(1, 100)
            }
            self.create_task(task_data)
            self.think()


# Specialized service-specific users

class UserServiceFocusedUser(UserServiceUser):
    """
    User focused exclusively on user service operations
    """
    
    wait_time = between(1.0, 4.0)
    
    @task(4)
    def user_crud_operations(self):
        """Focus on user CRUD operations"""
        # Create user
        user_data = {
            "name": f"focused_user_{random.randint(1, 5000)}",
            "email": f"focused_{random.randint(1, 5000)}@service.com",
            "age": random.randint(18, 65)
        }
        
        response = self.create_user(user_data)
        self.think()
        
        if response and hasattr(response, 'status_code') and response.status_code == 201:
            user_data_resp = response.json()
            if user_data_resp and isinstance(user_data_resp, dict):
                user_id = user_data_resp.get("id")
                if user_id:
                    # Read back the user
                    self.get_user_by_id(user_id)
                    self.think()
    
    @task(3)
    def user_browsing(self):
        """Heavy user browsing"""
        self.get_users()
        self.think()
        
        # Get specific users
        for _ in range(2):
            user_id = random.randint(1, 100)
            self.get_user_by_id(user_id)
            self.think()
    
    @task(1)
    def health_monitoring(self):
        """Monitor user service health"""
        # Simple health check via GET /users/
        self.get_users()


class TaskServiceFocusedUser(TaskServiceUser):
    """
    User focused exclusively on task service operations
    """
    
    wait_time = between(1.0, 4.0)
    
    @task(4)
    def task_operations(self):
        """Focus on task operations"""
        # Create task
        task_data = {
            "title": f"Focused Task {random.randint(1, 1000)}",
            "description": "Task from focused user",
            "user_id": random.randint(1, 50)
        }
        
        response = self.create_task(task_data)
        self.think()
        
        if response and hasattr(response, 'status_code') and response.status_code == 201:
            task_data_resp = response.json()
            if task_data_resp and isinstance(task_data_resp, dict):
                task_id = task_data_resp.get("id")
                if task_id:
                    self.get_task_by_id(task_id)
    
    @task(3)
    def task_browsing(self):
        """Heavy task browsing"""
        self.get_tasks()
        self.think()
        
        # Get specific tasks
        for _ in range(2):
            task_id = random.randint(1, 100)
            self.get_task_by_id(task_id)
            self.think()
    
    @task(1)
    def health_monitoring(self):
        """Monitor task service health"""
        # Simple health check via GET /tasks/
        self.get_tasks()