"""
Advanced spike testing scenario with realistic load patterns.
Migrated and improved from original locust_spike_test.py

Workload Pattern:
- Ramp up to baseline (50 RPS), hold for 30s
- Spike to peak load (75 RPS) for 30s  
- Repeat for configured cycles
- Ramp down to zero

Run with: LOCUST_THINK_TIME=1.0 locust -f spike_test.py --users 75 --spawn-rate 5 --run-time 300s --headless
"""

import os
import sys
import random
import time
import json

# Add parent directories to path
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from core.config import get_config
from core.base_users import UserServiceUser, TaskServiceUser
from load_shapes.load_patterns import SpikeLoadShape
from locust import task, between

config = get_config()

print(f"🚀 Advanced Spike Test Configuration:")
print(f"   Think Time: {config.think_time}s")
print(f"   User Service: {config.user_service_url}")  
print(f"   Task Service: {config.task_service_url}")
print(f"   Baseline Users: {getattr(config, 'baseline_users', 50)}")
print(f"   Spike Users: {getattr(config, 'spike_users', 75)}")
print(f"   Spike Cycles: {getattr(config, 'spike_cycles', 3)}")

class SpikeTaskServiceUser(TaskServiceUser):
    """
    Enhanced Task Service user for spike testing with realistic patterns
    """
    weight = 2  # 2:1 ratio for task vs user service
    wait_time = between(0.5, 2.0)
    host = config.task_service_url
    
    def on_start(self):
        self.task_ids = []
        self.current_spike_phase = "baseline"
    
    @task(4)
    def get_all_tasks(self):
        """Fetch all tasks - primary read operation during spikes"""
        response = self.client.get("/tasks/")
        self.think()
        if response.status_code == 200:
            try:
                tasks = response.json()
                if isinstance(tasks, list):
                    # Store task IDs for future operations
                    self.task_ids = [task.get('id') for task in tasks[:10] if task.get('id')]
            except json.JSONDecodeError:
                pass
    
    @task(3)
    def create_task(self):
        """Create new task - tests write capacity during spikes"""
        timestamp = int(time.time() * 1000000)
        unique_id = f"{timestamp}_{random.randint(10000, 99999)}"
        task_data = {
            "title": f"Spike Test Task {unique_id}",
            "description": f"Created during spike test at {time.time()}",
            "priority": random.choice(["low", "medium", "high"]),
            "status": "pending"
        }
        
        response = self.client.post("/tasks/", json=task_data)
        self.think()
        if response.status_code == 200:
            try:
                created_task = response.json()
                if created_task.get('id'):
                    self.task_ids.append(created_task['id'])
            except json.JSONDecodeError:
                pass
    
    @task(2)
    def get_specific_task(self):
        """Get specific task by ID - common during spikes"""
        if self.task_ids:
            task_id = random.choice(self.task_ids)
            response = self.client.get(f"/tasks/{task_id}")
            self.think()
            if response.status_code == 404:
                # Task might have been deleted, remove from our list
                self.task_ids.remove(task_id)
        else:
            # No tasks available, fetch some first
            self.get_all_tasks()
    
    @task(1)
    def health_check(self):
        """Health check endpoint"""
        self.client.get("/")
        self.think()

class SpikeUserServiceUser(UserServiceUser):
    """
    Enhanced User Service user for spike testing with realistic patterns
    """
    weight = 1  # 2:1 ratio for task vs user service  
    wait_time = between(0.8, 2.5)
    host = config.user_service_url
    
    def on_start(self):
        self.user_ids = []
        self.current_spike_phase = "baseline"
    
    @task(4)
    def get_all_users(self):
        """Fetch all users - primary operation"""
        response = self.client.get("/users/")
        self.think()
        if response.status_code == 200:
            try:
                users = response.json()
                if isinstance(users, list):
                    # Store some user IDs for future operations
                    self.user_ids = [user.get('id') for user in users[:10] if user.get('id')]
            except json.JSONDecodeError:
                pass
    
    @task(3)
    def create_user(self):
        """Create new user - tests write capacity during spikes"""
        timestamp = int(time.time() * 1000000)
        unique_id = f"{timestamp}_{random.randint(10000, 99999)}"
        user_data = {
            "username": f"spiketest_user_{unique_id}",
            "email": f"spike_{unique_id}@testload.com",
            "full_name": f"Spike Test User {unique_id}"
        }
        
        response = self.client.post("/users/", json=user_data)
        self.think()
        if response.status_code == 200:
            try:
                created_user = response.json()
                if created_user.get('id'):
                    self.user_ids.append(created_user['id'])
            except json.JSONDecodeError:
                pass
    
    @task(2)
    def get_specific_user(self):
        """Get specific user by ID"""
        if self.user_ids:
            user_id = random.choice(self.user_ids)
            response = self.client.get(f"/users/{user_id}")
            self.think()
            if response.status_code == 404:
                # User might have been deleted, remove from our list
                self.user_ids.remove(user_id)
        else:
            # No users available, fetch some first
            self.get_all_users()

# Export user classes for Locust to discover
__all__ = ['SpikeTaskServiceUser', 'SpikeUserServiceUser', 'SpikeLoadShape']

# Set the load shape if running directly
if __name__ == "__main__":
    # This will be used if running: locust -f spike_test.py
    from locust import HttpUser
    
    class DefaultSpikeUser(SpikeTestUser):
        """Default spike user when running directly"""
        pass