from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from . import model, schema
from .database import get_db

router = APIRouter()

@router.post("/", response_model=schema.Task)
def create_task(task: schema.TaskCreate, db: Session = Depends(get_db)):
    db_task = model.Task(title=task.title, description=task.description)
    db.add(db_task)
    db.commit()
    db.refresh(db_task)
    return db_task

@router.get("/", response_model=list[schema.Task])
def list_tasks(skip: int = 0, limit: int = 100, db: Session = Depends(get_db)):
    tasks = db.query(model.Task).offset(skip).limit(limit).all()
    return tasks

@router.get("/{task_id}", response_model=schema.Task)
def read_task(task_id: int, db: Session = Depends(get_db)):
    db_task = db.query(model.Task).filter(model.Task.id == task_id).first()
    if db_task is None:
        raise HTTPException(status_code=404, detail="Task not found")
    return db_task