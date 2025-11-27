"""
Advanced throughput testing scenario for sustained load testing.
Migrated and improved from original locust_throughput_test.py

Target: Precise RPS control with realistic user behavior patterns
- Task Service: 50 RPS target
- User Service: 30 RPS target
- Sustained load testing with constant throughput

Run with: LOCUST_THINK_TIME=1.0 locust -f throughput_test.py --users 100 --spawn-rate 5 --run-time 600s --headless
"""

import os
import sys
import random
import time

# Add parent directories to path
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from core.config import get_config
from core.base_users import UserServiceUser, TaskServiceUser
from load_shapes.load_patterns import ThroughputLoadShape
from locust import task, constant_throughput

config = get_config()

print(f"📊 Advanced Throughput Test Configuration:")
print(f"   Think Time: {config.think_time}s")
print(f"   Target Users: {getattr(config, 'target_users', 100)}")
print(f"   Ramp Up Time: {getattr(config, 'ramp_up_time', 60)}s")
print(f"   Steady Time: {getattr(config, 'steady_time', 300)}s")
print(f"   User Service: {config.user_service_url}")
print(f"   Task Service: {config.task_service_url}")

class ThroughputTaskServiceUser(TaskServiceUser):
    """
    Task Service user optimized for throughput testing with precise RPS control.
    Target: 50 requests per second
    """
    host = config.task_service_url
    wait_time = constant_throughput(0.5)  # 0.5 tasks per second per user
    weight = 3  # Higher weight for more load
    
    @task(5)
    def get_tasks_list(self):
        """Get all tasks - highest frequency operation for throughput"""
        with self.client.get("/tasks/", catch_response=True) as response:
            if response.status_code == 200:
                response.success()
            else:
                response.failure(f"Got status code {response.status_code}")
        self.think()
    
    @task(3)
    def get_root_health(self):
        """Health check endpoint - consistent load"""
        with self.client.get("/", catch_response=True) as response:
            if response.status_code == 200:
                response.success()
            else:
                response.failure(f"Health check failed: {response.status_code}")
        self.think()
    
    @task(2)
    def create_new_task(self):
        """Create new task - sustained write load"""
        timestamp = int(time.time() * 1000000)
        unique_id = f"{timestamp}_{random.randint(1000, 9999)}"
        task_data = {
            "title": f"Throughput Test Task {unique_id}",
            "description": f"Automated task created during throughput test at {time.time()}",
            "completed": random.choice([False, False, False, True])  # Mostly incomplete
        }
        
        with self.client.post("/tasks/", json=task_data, catch_response=True) as response:
            if response.status_code == 200:
                response.success()
            else:
                response.failure(f"Task creation failed: {response.status_code}")
        self.think()
    
    @task(1)
    def get_random_task(self):
        """Get specific task by ID - lower frequency read"""
        task_id = random.randint(1, 100)  # Assume tasks exist in this range
        with self.client.get(f"/tasks/{task_id}", catch_response=True) as response:
            if response.status_code == 200:
                response.success()
            elif response.status_code == 404:
                response.success()  # Expected for non-existent tasks
            else:
                response.failure(f"Unexpected status: {response.status_code}")
        self.think()

class ThroughputUserServiceUser(UserServiceUser):
    """
    User Service user optimized for throughput testing with precise RPS control.
    Target: 30 requests per second
    """
    host = config.user_service_url
    wait_time = constant_throughput(0.3)  # 0.3 tasks per second per user
    weight = 2  # Moderate weight
    
    @task(5)
    def get_users_list(self):
        """Get all users - primary read operation"""
        with self.client.get("/users/", catch_response=True) as response:
            if response.status_code == 200:
                response.success()
            else:
                response.failure(f"Got status code {response.status_code}")
        self.think()
    
    @task(3)
    def create_new_user(self):
        """Create new user - sustained write operations"""
        timestamp = int(time.time() * 1000000)
        unique_id = f"{timestamp}_{random.randint(1000, 9999)}"
        user_data = {
            "username": f"throughput_user_{unique_id}",
            "email": f"throughput_{unique_id}@testload.com",
            "full_name": f"Throughput Test User {unique_id}"
        }
        
        with self.client.post("/users/", json=user_data, catch_response=True) as response:
            if response.status_code == 200:
                response.success()
            else:
                response.failure(f"User creation failed: {response.status_code}")
        self.think()
    
    @task(2)
    def get_random_user(self):
        """Get specific user by ID - moderate frequency reads"""
        user_id = random.randint(1, 100)  # Assume users exist in this range
        with self.client.get(f"/users/{user_id}", catch_response=True) as response:
            if response.status_code == 200:
                response.success()
            elif response.status_code == 404:
                response.success()  # Expected for non-existent users
            else:
                response.failure(f"Unexpected status: {response.status_code}")
        self.think()

# Export for Locust to discover
__all__ = ['ThroughputTaskServiceUser', 'ThroughputUserServiceUser', 'ThroughputLoadShape']

if __name__ == "__main__":
    print("Use: locust -f throughput_test.py --web-host 0.0.0.0")