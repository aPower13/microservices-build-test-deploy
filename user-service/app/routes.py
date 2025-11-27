from fastapi import APIRouter, Depends, HTTPException, Request
from fastapi.exceptions import RequestValidationError
from sqlalchemy.orm import Session
from sqlalchemy.exc import IntegrityError
from pydantic import ValidationError
from . import models, schemas
from .database import get_db
import logging

# Initialize the router
router = APIRouter()

# Set up logging
logger = logging.getLogger(__name__)

# Create a new user endpoint
@router.post("/", response_model=schemas.User)
def create_user(user: schemas.UserCreate, db: Session = Depends(get_db)):
    try:
        # Convert email to string for database operations
        email_str = str(user.email)
        
        # Check if user with same email already exists (usernames can be duplicated)
        existing_email = db.query(models.User).filter(models.User.email == email_str).first()
        if existing_email:
            raise HTTPException(
                status_code=422,
                detail=f"User with email '{email_str}' already exists"
            )
        
        # Create the new user
        db_user = models.User(
            username=user.username.strip(),
            email=email_str,
            full_name=user.full_name.strip()
        )
        db.add(db_user)
        db.commit()
        db.refresh(db_user)
        
        logger.info(f"Created user: {user.username}")
        return db_user
        
    except IntegrityError as e:
        db.rollback()
        logger.error(f"Database integrity error creating user: {e}")
        raise HTTPException(
            status_code=422,
            detail="User creation failed due to data integrity constraint"
        )
    except ValidationError as e:
        logger.error(f"Pydantic validation error creating user: {e}")
        raise HTTPException(
            status_code=422,
            detail=f"Validation error: {str(e)}"
        )
    except RequestValidationError as e:
        logger.error(f"FastAPI request validation error: {e}")
        raise HTTPException(
            status_code=422,
            detail=f"Request validation error: {str(e)}"
        )
    except ValueError as e:
        logger.error(f"Value error creating user: {e}")
        raise HTTPException(
            status_code=422,
            detail=f"Invalid data: {str(e)}"
        )
    except Exception as e:
        db.rollback()
        logger.error(f"Unexpected error creating user: {type(e).__name__}: {e}")
        raise HTTPException(
            status_code=500,
            detail=f"Internal server error during user creation: {type(e).__name__}"
        )

# Get all users endpoint
@router.get("/", response_model=list[schemas.User])
def list_users(skip: int = 0, limit: int = 100, db: Session = Depends(get_db)):
    users = db.query(models.User).offset(skip).limit(limit).all()
    return users

# Get a user by ID endpoint
@router.get("/{user_id}", response_model=schemas.User)
def read_user(user_id: int, db: Session = Depends(get_db)):
    db_user = db.query(models.User).filter(models.User.id == user_id).first()
    if db_user is None:
        raise HTTPException(status_code=404, detail="User not found")
    return db_user