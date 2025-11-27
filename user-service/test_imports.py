#!/usr/bin/env python3

import sys
import os

# Add the current directory to Python path
current_dir = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, current_dir)

print(f"Current directory: {current_dir}")
print(f"Python path: {sys.path[:3]}")  # Show first 3 entries

try:
    print("Attempting to import app.main...")
    import app.main
    print("✓ Successfully imported app.main")
    
    if hasattr(app.main, 'app'):
        print("✓ Found 'app' attribute in app.main")
        print(f"App type: {type(app.main.app)}")
    else:
        print("✗ 'app' attribute not found in app.main")
        print(f"Available attributes: {[attr for attr in dir(app.main) if not attr.startswith('_')]}")
        
except ImportError as e:
    print(f"✗ Import failed: {e}")
    
# Try importing each module individually
modules = ['app', 'app.database', 'app.models', 'app.routes', 'app.schemas']
for module in modules:
    try:
        __import__(module)
        print(f"✓ {module}")
    except ImportError as e:
        print(f"✗ {module}: {e}")