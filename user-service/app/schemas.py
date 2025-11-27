from pydantic import BaseModel, EmailStr, field_validator, ConfigDict
from typing import Optional
import re

# Define the UserCreate schema
class UserCreate(BaseModel):
    username: str
    email: EmailStr
    full_name: str
    
    # Pydantic v2 configuration
    model_config = ConfigDict(
        str_strip_whitespace=True,  # Automatically strip whitespace
        validate_assignment=True,   # Validate on assignment
        extra="forbid"             # Forbid extra fields
    )
    
    @field_validator('username')
    @classmethod
    def validate_username(cls, v: str) -> str:
        if not v or len(v.strip()) == 0:
            raise ValueError('Username cannot be empty')
        if len(v) < 1:  # Changed from 2 to 1 to allow single character usernames
            raise ValueError('Username must be at least 1 character long')
        if len(v) > 50:
            raise ValueError('Username must be less than 50 characters')
        # Allow alphanumeric, underscore, hyphen, dot, and unicode letters (for international support)
        if not re.match(r'^[\w.-]+$', v, re.UNICODE):
            raise ValueError('Username can only contain letters, numbers, dots, underscores, and hyphens')
        return v.strip()
    
    @field_validator('full_name')
    @classmethod
    def validate_full_name(cls, v: str) -> str:
        if not v or len(v.strip()) == 0:
            raise ValueError('Full name cannot be empty')
        if len(v.strip()) < 1:  # Changed from 2 to 1 to allow single character names
            raise ValueError('Full name must be at least 1 character long')
        if len(v) > 100:
            raise ValueError('Full name must be less than 100 characters')
        return v.strip()
    
    @field_validator('email')
    @classmethod
    def validate_email(cls, v: EmailStr) -> EmailStr:
        email_str = str(v)
        if len(email_str) > 254:  # RFC 5321 limit
            raise ValueError('Email address is too long')
        return v

# Define the User schema
class User(BaseModel):
    id: int
    username: str
    email: EmailStr
    full_name: str

    # Pydantic v2 configuration
    model_config = ConfigDict(
        from_attributes=True  # Enable ORM mode to work with SQLAlchemy models (updated for Pydantic v2)
    )