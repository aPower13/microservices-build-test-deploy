"""
Core configuration module for Locust load tests.
Provides configurable think time and other test parameters.
"""

import os
import argparse
import yaml
from typing import Dict, Any, Optional
from dataclasses import dataclass


@dataclass
class LoadTestConfig:
    """Configuration class for load test parameters"""
    
    # Think time configuration
    think_time: float = 1.0
    think_time_min: float = 0.5
    think_time_max: float = 2.0
    
    # Service URLs
    task_service_url: str = "http://localhost:8001"
    user_service_url: str = "http://localhost:8002"
    
    # Load test parameters
    default_users: int = 10
    spawn_rate: int = 2
    run_time: str = "60s"
    
    # Test behavior
    debug_mode: bool = False
    verbose_logging: bool = False
    
    def __post_init__(self):
        """Validate configuration after initialization"""
        if self.think_time < 0:
            self.think_time = 0
        if self.think_time_min < 0:
            self.think_time_min = 0
        if self.think_time_max < self.think_time_min:
            self.think_time_max = self.think_time_min


class ConfigManager:
    """Manages configuration from multiple sources with priority order"""
    
    def __init__(self):
        self._config = LoadTestConfig()
        self._load_configuration()
    
    def _load_configuration(self):
        """Load configuration from multiple sources in priority order:
        1. Command line arguments (highest priority)
        2. Environment variables
        3. YAML configuration file
        4. Default values (lowest priority)
        """
        # Step 1: Load from YAML if available
        self._load_from_yaml()
        
        # Step 2: Load from environment variables
        self._load_from_environment()
        
        # Step 3: Load from command line arguments
        self._load_from_command_line()
    
    def _load_from_yaml(self):
        """Load configuration from YAML files"""
        yaml_files = [
            'load-test.yml',
            'locust-config.yml',
            'config.yaml',
            'config/simple_config.yaml'
        ]
        
        for yaml_file in yaml_files:
            if os.path.exists(yaml_file):
                try:
                    with open(yaml_file, 'r') as f:
                        data = yaml.safe_load(f)
                    
                    # Extract Locust-specific configuration
                    locust_config = data.get('modules', {}).get('locust', {})
                    if locust_config:
                        self._apply_yaml_config(locust_config)
                    
                    # Also check for global settings
                    settings = data.get('settings', {})
                    if settings:
                        self._apply_yaml_config(settings)
                        
                    print(f"✅ Loaded configuration from {yaml_file}")
                    break
                        
                except Exception as e:
                    print(f"⚠️ Error loading {yaml_file}: {e}")
    
    def _apply_yaml_config(self, config: Dict[str, Any]):
        """Apply configuration from YAML data"""
        if 'think_time' in config:
            self._config.think_time = float(config['think_time'])
        
        if 'think_time_min' in config:
            self._config.think_time_min = float(config['think_time_min'])
            
        if 'think_time_max' in config:
            self._config.think_time_max = float(config['think_time_max'])
        
        if 'task_service_url' in config:
            self._config.task_service_url = str(config['task_service_url'])
            
        if 'user_service_url' in config:
            self._config.user_service_url = str(config['user_service_url'])
        
        if 'users' in config:
            self._config.default_users = int(config['users'])
            
        if 'spawn_rate' in config:
            self._config.spawn_rate = int(config['spawn_rate'])
            
        if 'run_time' in config:
            self._config.run_time = str(config['run_time'])
            
        if 'debug' in config:
            self._config.debug_mode = bool(config['debug'])
            
        if 'verbose' in config:
            self._config.verbose_logging = bool(config['verbose'])
    
    def _load_from_environment(self):
        """Load configuration from environment variables"""
        env_mappings = {
            'LOCUST_THINK_TIME': ('think_time', float),
            'LOCUST_THINK_TIME_MIN': ('think_time_min', float),
            'LOCUST_THINK_TIME_MAX': ('think_time_max', float),
            'TASK_SERVICE_URL': ('task_service_url', str),
            'USER_SERVICE_URL': ('user_service_url', str),
            'LOCUST_USERS': ('default_users', int),
            'LOCUST_SPAWN_RATE': ('spawn_rate', int),
            'LOCUST_RUN_TIME': ('run_time', str),
            'LOCUST_DEBUG': ('debug_mode', lambda x: x.lower() in ('true', '1', 'yes')),
            'LOCUST_VERBOSE': ('verbose_logging', lambda x: x.lower() in ('true', '1', 'yes'))
        }
        
        for env_var, (attr_name, converter) in env_mappings.items():
            value = os.getenv(env_var)
            if value is not None:
                try:
                    converted_value = converter(value)
                    setattr(self._config, attr_name, converted_value)
                    if self._config.verbose_logging:
                        print(f"📝 Set {attr_name} = {converted_value} from {env_var}")
                except (ValueError, TypeError) as e:
                    print(f"⚠️ Invalid value for {env_var}: {value} ({e})")
    
    def _load_from_command_line(self):
        """Load configuration from command line arguments"""
        parser = argparse.ArgumentParser(
            description='Configurable Locust Load Test',
            formatter_class=argparse.ArgumentDefaultsHelpFormatter
        )
        
        # Think time arguments
        parser.add_argument(
            '--think-time', 
            type=float, 
            help='Think time in seconds between requests'
        )
        parser.add_argument(
            '--think-time-min', 
            type=float, 
            help='Minimum think time for random ranges'
        )
        parser.add_argument(
            '--think-time-max', 
            type=float, 
            help='Maximum think time for random ranges'
        )
        
        # Service URLs
        parser.add_argument(
            '--task-service-url', 
            type=str, 
            help='Task service base URL'
        )
        parser.add_argument(
            '--user-service-url', 
            type=str, 
            help='User service base URL'
        )
        
        # Load test parameters
        parser.add_argument(
            '--users', 
            type=int, 
            help='Number of users to simulate'
        )
        parser.add_argument(
            '--spawn-rate', 
            type=int, 
            help='Rate at which users are spawned'
        )
        parser.add_argument(
            '--run-time', 
            type=str, 
            help='Test run duration (e.g., 60s, 5m)'
        )
        
        # Debug options
        parser.add_argument(
            '--debug', 
            action='store_true', 
            help='Enable debug mode'
        )
        parser.add_argument(
            '--verbose', 
            action='store_true', 
            help='Enable verbose logging'
        )
        
        # Parse known arguments (ignore unknown ones for Locust compatibility)
        args, unknown = parser.parse_known_args()
        
        # Apply command line arguments (highest priority)
        if args.think_time is not None:
            self._config.think_time = args.think_time
        if args.think_time_min is not None:
            self._config.think_time_min = args.think_time_min
        if args.think_time_max is not None:
            self._config.think_time_max = args.think_time_max
        if args.task_service_url is not None:
            self._config.task_service_url = args.task_service_url
        if args.user_service_url is not None:
            self._config.user_service_url = args.user_service_url
        if args.users is not None:
            self._config.default_users = args.users
        if args.spawn_rate is not None:
            self._config.spawn_rate = args.spawn_rate
        if args.run_time is not None:
            self._config.run_time = args.run_time
        if args.debug:
            self._config.debug_mode = True
        if args.verbose:
            self._config.verbose_logging = True
        
        # Validate final configuration
        self._config.__post_init__()
        
        if self._config.verbose_logging or self._config.debug_mode:
            self.print_configuration()
    
    def print_configuration(self):
        """Print current configuration"""
        print("\n🔧 Load Test Configuration:")
        print(f"   Think Time: {self._config.think_time}s")
        print(f"   Think Time Range: {self._config.think_time_min}s - {self._config.think_time_max}s")
        print(f"   Task Service: {self._config.task_service_url}")
        print(f"   User Service: {self._config.user_service_url}")
        print(f"   Users: {self._config.default_users}")
        print(f"   Spawn Rate: {self._config.spawn_rate}")
        print(f"   Run Time: {self._config.run_time}")
        print(f"   Debug Mode: {self._config.debug_mode}")
        print(f"   Verbose: {self._config.verbose_logging}")
        print()
    
    @property
    def config(self) -> LoadTestConfig:
        """Get the current configuration"""
        return self._config


# Global configuration instance
_config_manager = None

def get_config() -> LoadTestConfig:
    """Get the global configuration instance"""
    global _config_manager
    if _config_manager is None:
        _config_manager = ConfigManager()
    return _config_manager.config

def reload_config():
    """Reload configuration from all sources"""
    global _config_manager
    _config_manager = ConfigManager()
    return _config_manager.config