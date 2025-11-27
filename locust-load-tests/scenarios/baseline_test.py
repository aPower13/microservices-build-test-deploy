"""
Simple baseline load test for FastAPI microservices.
Clean implementation without complex inheritance for immediate testing.
"""
import os
import time
import random
from locust import HttpUser, task, between

# Configuration
USER_SERVICE_URL = "http://localhost:8002"
TASK_SERVICE_URL = "http://localhost:8001"
THINK_TIME = float(os.environ.get('LOCUST_THINK_TIME', 1.0))

print(f"🚀 Simple Baseline Load Test Configuration:")
print(f"   Think Time: {THINK_TIME}s")
print(f"   Task Service: {TASK_SERVICE_URL}")
print(f"   User Service: {USER_SERVICE_URL}")

class TaskServiceUser(HttpUser):
    """Simple Task Service user with configurable think time"""
    host = TASK_SERVICE_URL
    wait_time = between(1, 3)
    weight = 1
    
    def think(self):
        """Configurable think time"""
        time.sleep(THINK_TIME)
    
    @task(3)
    def get_tasks(self):
        """Get all tasks - primary operation"""
        with self.client.get("/tasks/", catch_response=True) as response:
            if response.status_code == 200:
                response.success()
            else:
                response.failure(f"Failed to get tasks: {response.status_code}")
        self.think()
    
    @task(2)
    def health_check(self):
        """Task service health check"""
        with self.client.get("/", catch_response=True) as response:
            if response.status_code == 200:
                response.success()
            else:
                response.failure(f"Health check failed: {response.status_code}")
        self.think()
    
    @task(1)
    def create_task(self):
        """Create a new task"""
        unique_id = int(time.time() * 1000000) + random.randint(1000, 9999)
        task_data = {
            "title": f"Baseline Task {unique_id}",
            "description": f"Task created during baseline test {unique_id}"
        }
        
        with self.client.post("/tasks/", json=task_data, catch_response=True) as response:
            if response.status_code == 200:
                response.success()
            else:
                response.failure(f"Task creation failed: {response.status_code}")
        self.think()

class UserServiceUser(HttpUser):
    """Simple User Service user with configurable think time"""
    host = USER_SERVICE_URL
    wait_time = between(1, 3)
    weight = 1
    
    def think(self):
        """Configurable think time"""
        time.sleep(THINK_TIME)
    
    @task(3)
    def get_users(self):
        """Get all users - primary operation"""
        with self.client.get("/users/", catch_response=True) as response:
            if response.status_code == 200:
                response.success()
            else:
                response.failure(f"Failed to get users: {response.status_code}")
        self.think()
    
    @task(2)
    def health_check(self):
        """User service health check"""
        with self.client.get("/", catch_response=True) as response:
            if response.status_code == 200:
                response.success()
            else:
                response.failure(f"Health check failed: {response.status_code}")
        self.think()
    
    @task(1)
    def create_user(self):
        """Create a new user"""
        unique_id = int(time.time() * 1000000) + random.randint(1000, 9999)
        user_data = {
            "username": f"baseline_user_{unique_id}",
            "email": f"baseline_{unique_id}@test.com",
            "full_name": f"Baseline User {unique_id}"
        }
        
        with self.client.post("/users/", json=user_data, catch_response=True) as response:
            if response.status_code == 200:
                response.success()
            else:
                response.failure(f"User creation failed: {response.status_code}")
        self.think()

if __name__ == "__main__":
    print("Use: LOCUST_THINK_TIME=1.0 locust -f simple_baseline_test.py --users 20 --spawn-rate 2 --run-time 60s --headless --html report.html")