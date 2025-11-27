#!/usr/bin/env python3
"""
Migration script to convert original load-tests/*.py scripts to use the new modular framework.

Usage:
    python migrate_scripts.py
    
This will:
1. Create migrated versions of original scripts in locust-load-tests/migrated/
2. Replace hardcoded time.sleep(1) with configurable self.think()
3. Update imports to use new base classes
4. Add configuration support
"""

import os
import re
import shutil
from pathlib import Path

def migrate_locust_script(original_path, migrated_path):
    """Migrate a single Locust script to use the modular framework"""
    
    print(f"Migrating: {original_path} -> {migrated_path}")
    
    with open(original_path, 'r') as f:
        content = f.read()
    
    # Replace imports
    content = re.sub(
        r'from locust import HttpUser, task, between',
        'import sys\nimport os\nsys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))\nfrom core.base_users import MultiServiceUser\nfrom locust import task, between',
        content
    )
    
    # Replace HttpUser with MultiServiceUser
    content = re.sub(r'class (\w+)\(HttpUser\):', r'class \1(MultiServiceUser):', content)
    
    # Replace hardcoded URLs with configured ones (if they exist)
    content = re.sub(
        r'host = ["\']http://localhost:8000["\']',
        '# host configured via MultiServiceUser base class',
        content
    )
    
    # Replace time.sleep(1) with self.think()
    content = re.sub(r'time\.sleep\(1\)', 'self.think()', content)
    
    # Remove time import if it's only used for sleep
    if 'time.sleep' not in content and 'time.' not in content:
        content = re.sub(r'import time\n', '', content)
    
    # Replace manual request calls with base class methods where possible
    # Replace self.client.get("/users/") with self.get_all_users()
    content = re.sub(
        r'self\.client\.get\(["\']/?users/?["\']\)',
        'self.get_all_users()',
        content
    )
    
    # Replace self.client.get(f"/users/{user_id}") with self.get_user(user_id)
    content = re.sub(
        r'self\.client\.get\(f?["\']/?users/\{(\w+)\}["\']?\)',
        r'self.get_user(\1)',
        content
    )
    
    # Replace self.client.get("/tasks/") with self.get_all_tasks()
    content = re.sub(
        r'self\.client\.get\(["\']/?tasks/?["\']\)',
        'self.get_all_tasks()',
        content
    )
    
    # Replace self.client.get(f"/tasks/{task_id}") with self.get_task(task_id)  
    content = re.sub(
        r'self\.client\.get\(f?["\']/?tasks/\{(\w+)\}["\']?\)',
        r'self.get_task(\1)',
        content
    )
    
    # Replace POST user creation
    content = re.sub(
        r'self\.client\.post\(["\']/?users/?["\']\s*,\s*json=(\w+)\)',
        r'self.create_user(\1)',
        content
    )
    
    # Replace POST task creation  
    content = re.sub(
        r'self\.client\.post\(["\']/?tasks/?["\']\s*,\s*json=(\w+)\)',
        r'self.create_task(\1)',
        content
    )
    
    # Add configuration display at the top
    config_section = '''
# Migrated script - now uses modular framework with configurable think time
# Run with: locust -f {filename} --think-time 1.5
# Or via BZT: bzt ../config/simple_config.yaml

from core.config import get_config

config = get_config()
print(f"🔧 Configuration - Think Time: {{config.think_time}}s")
print(f"   User Service: {{config.user_service_url}}")
print(f"   Task Service: {{config.task_service_url}}")

'''.format(filename=os.path.basename(migrated_path))
    
    # Insert configuration section after imports
    import_end = content.find('\n\nclass')
    if import_end != -1:
        content = content[:import_end] + config_section + content[import_end:]
    else:
        # Fallback: add at the beginning after first import block
        lines = content.split('\n')
        insert_pos = 0
        for i, line in enumerate(lines):
            if line.startswith('import') or line.startswith('from'):
                continue
            elif line.strip() == '':
                continue
            else:
                insert_pos = i
                break
        
        lines.insert(insert_pos, config_section)
        content = '\n'.join(lines)
    
    # Write migrated content
    with open(migrated_path, 'w') as f:
        f.write(content)
    
    print(f"✅ Successfully migrated {original_path}")

def main():
    """Main migration function"""
    
    # Define paths
    project_root = Path(__file__).parent.parent
    original_dir = project_root / "load-tests"
    migrated_dir = project_root / "locust-load-tests" / "migrated"
    
    # Create migrated directory
    migrated_dir.mkdir(exist_ok=True)
    
    print("🔄 Starting migration from load-tests/ to locust-load-tests/migrated/")
    print(f"   Source: {original_dir}")
    print(f"   Target: {migrated_dir}")
    print()
    
    if not original_dir.exists():
        print(f"❌ Error: {original_dir} directory not found")
        return
    
    # Find all Python files in original directory
    python_files = list(original_dir.glob("*.py"))
    
    if not python_files:
        print(f"❌ No Python files found in {original_dir}")
        return
    
    print(f"Found {len(python_files)} files to migrate:")
    for file_path in python_files:
        print(f"   - {file_path.name}")
    print()
    
    # Migrate each file
    for original_file in python_files:
        migrated_file = migrated_dir / original_file.name
        
        try:
            migrate_locust_script(original_file, migrated_file)
        except Exception as e:
            print(f"❌ Error migrating {original_file.name}: {e}")
    
    print()
    print("🎉 Migration completed!")
    print()
    print("📋 Next steps:")
    print("1. Review the migrated files in locust-load-tests/migrated/")
    print("2. Test the migrated scripts:")
    print(f"   locust -f {migrated_dir}/[script_name].py --think-time 2.0")
    print("3. Customize user behaviors in user_behaviors/test_scenarios.py")  
    print("4. Use BZT configurations in config/ directory")
    print()
    print("💡 Configuration options:")
    print("   --think-time 1.5           # Override think time")
    print("   --user-service-url URL     # Override user service URL")
    print("   --task-service-url URL     # Override task service URL")
    print("   --config-file config.yaml  # Use YAML configuration")

if __name__ == "__main__":
    main()