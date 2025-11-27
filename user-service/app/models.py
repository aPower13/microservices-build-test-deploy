from sqlalchemy import Column, Integer, String
from .database import Base

# Define the User model
class User(Base):
    __tablename__ = "users"

    id = Column(Integer, primary_key=True, index=True)
    username = Column(String, index=True)
    email = Column(String, unique=True, index=True)  # Make email unique
    full_name = Column(String)