from pydantic import BaseModel

class TaskCreate(BaseModel):
    title: str
    description: str

class Task(BaseModel):
    id: int
    title: str
    description: str

    class Config:
        from_attributes = True  # Enable ORM mode to work with SQLAlchemy models (updated for Pydantic v2)