"""
Legacy load test scenario - migrated from original locustfile.py
This provides the original test patterns with configurable think time.
Run with: LOCUST_THINK_TIME=1.0 locust -f legacy_microservice_test.py --users 10 --spawn-rate 2 --run-time 60s --headless
"""

import os
import sys
import random
import time

# Add parent directories to path
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from core.config import get_config
from core.base_users import UserServiceUser, TaskServiceUser
from locust import task

config = get_config()

print(f"🔄 Legacy Microservice Test Configuration:")
print(f"   Think Time: {config.think_time}s")
print(f"   User Service: {config.user_service_url}")
print(f"   Task Service: {config.task_service_url}")

class LegacyUserServiceUser(UserServiceUser):
    """
    Legacy User Service load testing patterns with configurable think time.
    Migrated from original locustfile.py
    """
    weight = 1
    host = config.user_service_url
    
    def on_start(self):
        self.user_id = None
    
    @task(3)
    def get_users(self):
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
        if self.user_id:
            self.client.get(f"/users/{self.user_id}")
            self.think()
    
    @task(1)
    def create_user(self):
        timestamp = int(time.time() * 1000000)  # microseconds for uniqueness
        unique_id = f"{timestamp}_{random.randint(10000, 99999)}"
        user_data = {
            "username": f"loadtest_user_{unique_id}",
            "email": f"loadtest_{unique_id}@example.com",
            "full_name": f"Load Test User {unique_id}"
        }
        response = self.client.post("/users/", json=user_data)
        self.think()
        if response.status_code == 200:
            try:
                self.user_id = response.json()["id"]
            except:
                pass
    
    @task(1)
    def health_check_user(self):
        self.client.get("/")
        self.think()

class LegacyTaskServiceUser(TaskServiceUser):
    """
    Legacy Task Service load testing patterns with configurable think time.
    Migrated from original locustfile.py
    """
    weight = 1
    host = config.task_service_url
    
    def on_start(self):
        self.task_id = None
    
    @task(3)
    def get_tasks(self):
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
        if self.task_id:
            self.client.get(f"/tasks/{self.task_id}")
            self.think()
    
    @task(1)
    def create_task(self):
        timestamp = int(time.time() * 1000000)  # microseconds for uniqueness
        unique_id = f"{timestamp}_{random.randint(10000, 99999)}"
        task_data = {
            "title": f"Load Test Task {unique_id}",
            "description": f"Automated load test task created at {time.time()}"
        }
        response = self.client.post("/tasks/", json=task_data)
        self.think()
        if response.status_code == 200:
            try:
                self.task_id = response.json()["id"]
            except:
                pass
    
    @task(1)
    def health_check_task(self):
        self.client.get("/")
        self.think()

# Export for Locust to discover
__all__ = ['LegacyUserServiceUser', 'LegacyTaskServiceUser']

if __name__ == "__main__":
    print("Use: locust -f legacy_microservice_test.py --web-host 0.0.0.0")