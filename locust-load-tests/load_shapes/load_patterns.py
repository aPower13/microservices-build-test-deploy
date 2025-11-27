"""
Custom load shapes for different testing scenarios.
"""

from locust import LoadTestShape
from core.config import get_config


class SpikeLoadShape(LoadTestShape):
    """
    Spike load pattern: baseline → spike → recovery (repeated cycles)
    Configurable through command line and config files
    """
    
    def __init__(self):
        super().__init__()
        self.config = get_config()
        
        # Default spike configuration (can be overridden via config)
        self.baseline_users = getattr(self.config, 'baseline_users', 50)
        self.spike_users = getattr(self.config, 'spike_users', 75) 
        self.spike_cycles = getattr(self.config, 'spike_cycles', 3)
        self.phase_duration = getattr(self.config, 'phase_duration', 30)  # seconds
        self.spawn_rate = getattr(self.config, 'spawn_rate', 25)
        
        self.stages = self._generate_spike_stages()
    
    def _generate_spike_stages(self):
        """Generate spike test stages dynamically"""
        stages = []
        current_time = 0
        
        # Initial ramp up to baseline
        current_time += self.phase_duration
        stages.append({
            "duration": current_time,
            "users": self.baseline_users,
            "spawn_rate": self.spawn_rate // 2
        })
        
        # Spike cycles
        for cycle in range(self.spike_cycles):
            # Hold baseline
            current_time += self.phase_duration
            stages.append({
                "duration": current_time,
                "users": self.baseline_users,
                "spawn_rate": self.spawn_rate // 4
            })
            
            # Spike up
            current_time += 15  # Quick spike
            stages.append({
                "duration": current_time,
                "users": self.spike_users,
                "spawn_rate": self.spawn_rate
            })
            
            # Hold spike
            current_time += self.phase_duration
            stages.append({
                "duration": current_time,
                "users": self.spike_users,
                "spawn_rate": self.spawn_rate
            })
            
            # Recovery to baseline
            current_time += 15  # Quick recovery
            stages.append({
                "duration": current_time,
                "users": self.baseline_users,
                "spawn_rate": self.spawn_rate
            })
        
        # Final ramp down
        current_time += self.phase_duration
        stages.append({
            "duration": current_time,
            "users": 0,
            "spawn_rate": self.spawn_rate * 2
        })
        
        return stages
    
    def tick(self):
        """Define load pattern over time"""
        run_time = self.get_run_time()
        
        for stage in self.stages:
            if run_time < stage["duration"]:
                return (stage["users"], stage["spawn_rate"])
        
        return None  # End test


class ThroughputLoadShape(LoadTestShape):
    """
    Constant throughput load shape for sustained performance testing
    """
    
    def __init__(self):
        super().__init__()
        self.config = get_config()
        
        self.target_users = getattr(self.config, 'target_users', 100)
        self.ramp_up_time = getattr(self.config, 'ramp_up_time', 60)
        self.steady_time = getattr(self.config, 'steady_time', 300) 
        self.ramp_down_time = getattr(self.config, 'ramp_down_time', 60)
        self.spawn_rate = getattr(self.config, 'spawn_rate', 10)
    
    def tick(self):
        """Constant load with ramp up/down"""
        run_time = self.get_run_time()
        
        if run_time < self.ramp_up_time:
            # Ramp up phase
            users = int((run_time / self.ramp_up_time) * self.target_users)
            return (users, self.spawn_rate)
        
        elif run_time < (self.ramp_up_time + self.steady_time):
            # Steady state
            return (self.target_users, self.spawn_rate)
        
        elif run_time < (self.ramp_up_time + self.steady_time + self.ramp_down_time):
            # Ramp down phase
            remaining_time = self.ramp_down_time - (run_time - self.ramp_up_time - self.steady_time)
            users = int((remaining_time / self.ramp_down_time) * self.target_users)
            return (users, self.spawn_rate * 2)
        
        return None  # End test


class StepLoadShape(LoadTestShape):
    """
    Step load pattern: gradually increase load in steps
    """
    
    def __init__(self):
        super().__init__()
        self.config = get_config()
        
        self.step_users = getattr(self.config, 'step_users', 20)
        self.step_duration = getattr(self.config, 'step_duration', 60)
        self.max_users = getattr(self.config, 'max_users', 200)
        self.spawn_rate = getattr(self.config, 'spawn_rate', 5)
        
        self.steps = list(range(self.step_users, self.max_users + 1, self.step_users))
    
    def tick(self):
        """Step-wise load increase"""
        run_time = self.get_run_time()
        step_number = int(run_time // self.step_duration)
        
        if step_number < len(self.steps):
            return (self.steps[step_number], self.spawn_rate)
        
        return None  # End test


class SawtoothLoadShape(LoadTestShape):
    """
    Sawtooth load pattern: repeated ramp up and ramp down cycles
    """
    
    def __init__(self):
        super().__init__()
        self.config = get_config()
        
        self.min_users = getattr(self.config, 'min_users', 10)
        self.max_users = getattr(self.config, 'max_users', 100)
        self.cycle_duration = getattr(self.config, 'cycle_duration', 120)
        self.cycles = getattr(self.config, 'sawtooth_cycles', 5)
        self.spawn_rate = getattr(self.config, 'spawn_rate', 10)
    
    def tick(self):
        """Sawtooth load pattern"""
        run_time = self.get_run_time()
        total_duration = self.cycle_duration * self.cycles
        
        if run_time > total_duration:
            return None  # End test
        
        # Calculate position within current cycle
        cycle_position = run_time % self.cycle_duration
        cycle_progress = cycle_position / self.cycle_duration
        
        if cycle_progress <= 0.5:
            # Ramp up phase (first half of cycle)
            progress = cycle_progress * 2  # 0 to 1
            users = int(self.min_users + (self.max_users - self.min_users) * progress)
        else:
            # Ramp down phase (second half of cycle)  
            progress = (cycle_progress - 0.5) * 2  # 0 to 1
            users = int(self.max_users - (self.max_users - self.min_users) * progress)
        
        return (users, self.spawn_rate)


class CustomLoadShape(LoadTestShape):
    """
    Custom load shape that can be configured via YAML or command line
    """
    
    def __init__(self):
        super().__init__()
        self.config = get_config()
        
        # Load custom stages from config
        self.stages = getattr(self.config, 'custom_stages', [
            {"duration": 60, "users": 20, "spawn_rate": 5},
            {"duration": 180, "users": 50, "spawn_rate": 10},
            {"duration": 300, "users": 100, "spawn_rate": 15},
            {"duration": 420, "users": 50, "spawn_rate": 10},
            {"duration": 480, "users": 0, "spawn_rate": 20}
        ])
    
    def tick(self):
        """Custom configurable load pattern"""
        run_time = self.get_run_time()
        
        for stage in self.stages:
            if run_time < stage["duration"]:
                return (stage["users"], stage["spawn_rate"])
        
        return None  # End test