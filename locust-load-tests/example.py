#!/usr/bin/env python3
"""
Example script demonstrating the configurable think time system.

This shows how different configuration methods work and their priorities.
"""

import os
import sys

# Add parent directory to path for imports
current_dir = os.path.dirname(os.path.abspath(__file__))
parent_dir = os.path.dirname(current_dir)
sys.path.insert(0, parent_dir)

from core.config import get_config
from core.base_users import MultiServiceUser
from locust import task, between


class ExampleUser(MultiServiceUser):
    """
    Example user demonstrating configurable think time usage
    """
    
    wait_time = between(0.5, 2.0)  # Locust's built-in wait time
    
    @task(3)
    def example_user_workflow(self):
        """Example workflow with configurable think time"""
        
        # Get all users
        print(f"🔍 Getting all users...")
        self.get_all_users() 
        
        # Use configurable think time (respects --think-time, env vars, YAML config)
        print(f"💭 Thinking for {self.config.think_time} seconds...")
        self.think()
        
        # Create a new user
        user_data = {
            "name": "Example User",
            "email": "example@test.com",
            "age": 25
        }
        print(f"➕ Creating user: {user_data['name']}")
        response = self.create_user(user_data)
        
        if response and response.status_code == 201:
            user_id = response.json().get("id")
            print(f"✅ Created user with ID: {user_id}")
            
            # Think before next action
            self.think()
            
            # Get the specific user
            print(f"🔍 Getting user {user_id}...")
            self.get_user(user_id)
    
    @task(2)
    def example_task_workflow(self):
        """Example task workflow"""
        
        print(f"📋 Getting all tasks...")
        self.get_all_tasks()
        
        # Configurable think time
        self.think()
        
        # Create a task
        task_data = {
            "title": "Example Task",
            "description": "This is an example task for demonstration",
            "user_id": 1
        }
        print(f"➕ Creating task: {task_data['title']}")
        self.create_task(task_data)
    
    @task(1)  
    def health_check_workflow(self):
        """Health check workflow"""
        
        print(f"🏥 Checking service health...")
        self.check_user_service_health()
        
        self.think()
        
        self.check_task_service_health()


def demonstrate_configuration():
    """Demonstrate different configuration methods"""
    
    print("🎛️  Configuration Demo")
    print("=" * 50)
    
    config = get_config()
    
    print(f"Current Configuration:")
    print(f"   Think Time: {config.think_time} seconds")
    print(f"   User Service URL: {config.user_service_url}")
    print(f"   Task Service URL: {config.task_service_url}")
    print(f"   Spawn Rate: {getattr(config, 'spawn_rate', 'default')}")
    print()
    
    print("📝 Configuration Methods (in priority order):")
    print()
    
    print("1. Command Line Arguments (HIGHEST PRIORITY):")
    print("   locust -f example.py --think-time 2.5 --users 50")
    print("   locust -f example.py --user-service-url http://localhost:9000")
    print()
    
    print("2. Environment Variables:")
    print("   export LOCUST_THINK_TIME=3.0")
    print("   export LOCUST_USER_SERVICE_URL=http://production:8000")
    print("   locust -f example.py")
    print()
    
    print("3. BZT YAML Configuration:")
    print("   # In config/my_config.yaml:")
    print("   load_test_config:")
    print("     think_time: 1.5")
    print("     user_service_url: http://staging:8000")
    print("   ")
    print("   # Run with: bzt config/my_config.yaml")
    print("   # Or: locust -f example.py --config-file config/my_config.yaml")
    print()
    
    print("4. Default Values (LOWEST PRIORITY):")
    print("   think_time: 1.0")
    print("   user_service_url: http://localhost:8000")
    print()
    
    print("🚀 Try these examples:")
    print("   # Use command line override")
    print("   locust -f example.py --think-time 0.5 --users 10")
    print()
    print("   # Use environment variables")
    print("   LOCUST_THINK_TIME=2.0 locust -f example.py")
    print()
    print("   # Use BZT configuration") 
    print("   bzt ../config/simple_config.yaml")


if __name__ == "__main__":
    demonstrate_configuration()
    print()
    print("To run this example:")
    print("locust -f example.py --web-host 0.0.0.0 --think-time 2.0")