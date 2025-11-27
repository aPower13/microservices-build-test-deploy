"""
Comprehensive test scenario with correct endpoints.
Run with: LOCUST_THINK_TIME=1.5 locust -f comprehensive_test.py --users 10 --spawn-rate 2 --run-time 30s --headless
"""

import os
import sys
import random
import time

# Add parent directories to path
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from core.config import get_config
from locust import HttpUser, task, between

config = get_config()

print(f"🔧 Comprehensive Test Configuration:")
print(f"   Think Time: {config.think_time}s")
print(f"   User Service: {config.user_service_url}")
print(f"   Task Service: {config.task_service_url}")

class FixedUserServiceUser(HttpUser):
    """Comprehensive User Service user with correct endpoints"""
    
    host = "http://localhost:8002"  # User Service port
    wait_time = between(1, 3)
    weight = 1
    
    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self.config = get_config()
        self.user_id = None
    
    def think(self):
        """Use configurable think time"""
        time.sleep(self.config.think_time)
    
    @task(3)
    def get_users(self):
        """Get all users"""
        response = self.client.get("/users/")
        self.think()
        if response.status_code == 200:
            try:
                users = response.json()
                if users and len(users) > 0:
                    self.user_id = random.choice(users)["id"]
            except:
                pass
    
    @task(2)
    def get_user_by_id(self):
        """Get specific user"""
        if self.user_id:
            self.client.get(f"/users/{self.user_id}")
            self.think()
    
    @task(1)
    def create_user(self):
        """Create new user"""
        timestamp = int(time.time() * 1000000)
        unique_id = f"{timestamp}_{random.randint(10000, 99999)}"
        user_data = {
            "username": f"comprehensive_user_{unique_id}",
            "email": f"comprehensive_{unique_id}@test.com", 
            "full_name": f"Comprehensive Test User {unique_id}"
        }
        response = self.client.post("/users/", json=user_data)
        self.think()
        if response.status_code == 200:
            try:
                self.user_id = response.json()["id"]
            except:
                pass
    
    @task(1)
    def health_check(self):
        """Health check"""
        self.client.get("/")
        self.think()


class FixedTaskServiceUser(HttpUser):
    """Comprehensive Task Service user with correct endpoints"""
    
    host = "http://localhost:8001"  # Task Service port  
    wait_time = between(1, 3)
    weight = 1
    
    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self.config = get_config()
        self.task_id = None
    
    def think(self):
        """Use configurable think time"""
        time.sleep(self.config.think_time)
    
    @task(3)
    def get_tasks(self):
        """Get all tasks"""
        response = self.client.get("/tasks/")
        self.think()
        if response.status_code == 200:
            try:
                tasks = response.json()
                if tasks and len(tasks) > 0:
                    self.task_id = random.choice(tasks)["id"]
            except:
                pass
    
    @task(2) 
    def get_task_by_id(self):
        """Get specific task"""
        if self.task_id:
            self.client.get(f"/tasks/{self.task_id}")
            self.think()
    
    @task(1)
    def create_task(self):
        """Create new task"""
        timestamp = int(time.time() * 1000000)
        unique_id = f"{timestamp}_{random.randint(10000, 99999)}"
        task_data = {
            "title": f"Comprehensive Task {unique_id}",
            "description": f"Task created by comprehensive test at {time.time()}"
        }
        response = self.client.post("/tasks/", json=task_data)
        self.think()
        if response.status_code == 200:
            try:
                self.task_id = response.json()["id"]
            except:
                pass
    
    @task(1)
    def health_check(self):
        """Health check"""
        self.client.get("/")
        self.think()


if __name__ == "__main__":
    print("✅ Comprehensive test scenario ready!")
    print("Run with: locust -f comprehensive_test.py --users 10 --spawn-rate 2 --run-time 30s --headless")
    print("Or with custom think time: LOCUST_THINK_TIME=2.0 locust -f comprehensive_test.py --users 10")