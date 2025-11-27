#!/usr/bin/env python3

import sys
import os

# Add the current directory to Python path
current_dir = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, current_dir)

print("Testing step-by-step import of app.main...")

try:
    # Import the module
    import app.main as main_module
    print("✓ Module imported successfully")
    
    # Try to execute the module's code manually
    print("\nExecuting main.py content manually...")
    
    # Read and execute the file content
    with open('app/main.py', 'r') as f:
        code = f.read()
    
    print("File content:")
    print(code)
    print("\n" + "="*50)
    
    # Create a new namespace and execute the code
    namespace = {}
    exec(code, namespace)
    
    print("\nNamespace after execution:")
    for key, value in namespace.items():
        if not key.startswith('__'):
            print(f"  {key}: {type(value)}")
    
    if 'app' in namespace:
        print(f"\n✓ Found 'app' in namespace: {type(namespace['app'])}")
    else:
        print("\n✗ 'app' not found in namespace")
        
except Exception as e:
    print(f"✗ Error: {e}")
    import traceback
    traceback.print_exc()