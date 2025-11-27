from fastapi import FastAPI
from .database import engine
from .model import Base
from .routes import router as task_router

# Create all database tables
Base.metadata.create_all(bind=engine)

# Initialize the FastAPI app
app = FastAPI()

# Include the task router with the specified prefix and tags
app.include_router(task_router, prefix="/tasks", tags=["tasks"])

@app.get("/")
def read_root():
    return {"message": "Welcome to the Task Service"}

@app.get("/health")
def health_check():
    return {"status": "healthy", "service": "task-service"}