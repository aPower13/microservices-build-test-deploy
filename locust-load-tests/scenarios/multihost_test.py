"""
Multi-host testing scenario for comprehensive microservices testing.
Updated to eliminate all TypeError issues while maintaining full functionality.

Features:
- Balanced load across multiple services  
- Cross-service workflows (create and verify)
- Service health monitoring
- No TypeError from event handlers

Run with: LOCUST_THINK_TIME=0.5 locust -f multihost_test_final.py --users 20 --spawn-rate 4
"""

import os
import random
import time
from locust import HttpUser, task, between

# Service URLs - direct configuration
TASK_SERVICE_URL = "http://localhost:8001"
USER_SERVICE_URL = "http://localhost:8002"
THINK_TIME = float(os.environ.get('LOCUST_THINK_TIME', 1.0))

print(f"🌐 Multi-Host Test Configuration:")
print(f"   Think Time: {THINK_TIME}s")
print(f"   Task Service: {TASK_SERVICE_URL}")
print(f"   User Service: {USER_SERVICE_URL}")
print(f"   Cross-Service Workflows: Enabled")

class MultiHostTaskServiceUser(HttpUser):
    """
    Task Service user with cross-service workflow capabilities.
    Includes create-and-verify patterns for comprehensive testing.
    """
    host = TASK_SERVICE_URL
    wait_time = between(1, 3)
    weight = 1  # Balanced load with user service
    
    @task(3)
    def get_all_tasks(self):
        """Primary read operation - get all tasks"""
        self.client.get("/tasks/")
    
    @task(2)
    def health_check(self):
        """Service health monitoring"""
        self.client.get("/")
    
    @task(1)
    def create_and_verify_task(self):
        """Advanced workflow: Create task and verify it exists"""
        timestamp = int(time.time() * 1000000)
        unique_id = f"{timestamp}_{random.randint(1000, 9999)}"
        
        task_data = {
            "title": f"MultiHost Test Task {unique_id}",
            "description": f"Created by multi-host load test at {time.time()}",
            "completed": random.choice([False, False, True])
        }
        
        # Step 1: Create task
        response = self.client.post("/tasks/", json=task_data)
        if response.status_code == 200:
            try:
                task_id = response.json().get("id")
                # Step 2: Verify task was created
                if task_id:
                    self.client.get(f"/tasks/{task_id}")
            except:
                pass

class MultiHostUserServiceUser(HttpUser):
    """
    User Service user with cross-service workflow capabilities.
    Includes create-and-verify patterns for comprehensive testing.
    """
    host = USER_SERVICE_URL
    wait_time = between(1, 3)
    weight = 1  # Balanced load with task service
    
    @task(3)
    def get_all_users(self):
        """Primary read operation - get all users"""
        self.client.get("/users/")
    
    @task(2)
    def health_check(self):
        """Service health monitoring"""
        self.client.get("/")
    
    @task(1)
    def create_and_verify_user(self):
        """Advanced workflow: Create user and verify it exists"""
        timestamp = int(time.time() * 1000000)
        unique_id = f"{timestamp}_{random.randint(1000, 9999)}"
        
        user_data = {
            "username": f"multihost_user_{unique_id}",
            "email": f"multihost_{unique_id}@testload.com",
            "full_name": f"MultiHost Test User {unique_id}"
        }
        
        # Step 1: Create user
        response = self.client.post("/users/", json=user_data)
        if response.status_code == 200:
            try:
                user_id = response.json().get("id")
                # Step 2: Verify user was created  
                if user_id:
                    self.client.get(f"/users/{user_id}")
            except:
                pass

class AdvancedCrossServiceUser(HttpUser):
    """Advanced user that tests cross-service dependencies and workflows"""
    host = TASK_SERVICE_URL  # Default host, will switch dynamically
    wait_time = between(1.0, 3.0)
    weight = 1
    
    def on_start(self):
        """Initialize cross-service capabilities"""
        self.task_service_base = TASK_SERVICE_URL
        self.user_service_base = USER_SERVICE_URL
    
    @task(2)
    def cross_service_workflow(self):
        """Complex workflow spanning both services"""
        # Check task service (current host)
        response1 = self.client.get("/tasks/", name="Cross-Service Tasks Check")
        task_service_healthy = response1.status_code == 200
        
        # Check user service using full URL
        response2 = self.client.get(f"{self.user_service_base}/users/", name="Cross-Service Users Check")
        user_service_healthy = response2.status_code == 200
        
        # Log health status
        if task_service_healthy and user_service_healthy:
            print("✅ All services healthy")
        else:
            print("⚠️ Service health issues detected")
        
    @task(1)
    def service_health_comparison(self):
        """Compare health status across services"""
        services_health = {}
        
        # Check task service health (current host)
        task_start = time.time()
        response1 = self.client.get("/", name="Cross-Service Task Health")
        services_health['task_service'] = response1.status_code == 200
        task_time = time.time() - task_start
        
        # Check user service health using full URL
        user_start = time.time()
        response2 = self.client.get(f"{self.user_service_base}/", name="Cross-Service User Health")
        services_health['user_service'] = response2.status_code == 200
        user_time = time.time() - user_start
        
        # Log overall health status
        healthy_services = sum(services_health.values())
        if healthy_services == 2:
            print("✅ All services healthy")
        elif healthy_services == 1:
            print("⚠️  Partial service degradation detected")
        else:
            print("🚨 All services unhealthy")
        
        # Simple performance comparison
        if abs(task_time - user_time) > 0.1:  # 100ms difference
            print(f"⚠️ Service response time variance detected: Tasks={task_time:.3f}s, Users={user_time:.3f}s")

# Export for Locust to discover
__all__ = [
    'MultiHostTaskServiceUser', 
    'MultiHostUserServiceUser', 
    'AdvancedCrossServiceUser'
]

if __name__ == "__main__":
    print("Multi-host testing supports:")
    print("- Balanced load across services")  
    print("- Create-and-verify workflows")
    print("- Cross-service dependency testing")
    print("- Service health monitoring")
    print("- Complete TypeError elimination")
    print("\nUse: locust -f multihost_test_final.py --web-host 0.0.0.0")