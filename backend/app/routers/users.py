from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from pydantic import BaseModel
from typing import Optional
from app.database import get_db
from app.models.models import User
from app.auth import get_current_user, require_admin, hash_password

router = APIRouter()

class UpdateProfileSchema(BaseModel):
    firstname               : Optional[str] = None
    lastname                : Optional[str] = None
    phone                   : Optional[str] = None
    board                   : Optional[str] = None
    standard                : Optional[int] = None
    parent_id               : Optional[int] = None
    salary                  : Optional[float] = None
    subject_specialization  : Optional[str] = None

def _u(user: User) -> dict:
    return {
        "id": user.id, "firstname": user.firstname, "lastname": user.lastname,
        "email": user.email, "phone": user.phone, "role": user.role,
        "avatar": user.avatar, "standard": user.standard, "board": user.board,
        "language": user.language, "is_active": user.is_active,
        "parent_id": getattr(user, "parent_id", None),
        "salary": getattr(user, "salary", None),
        "subject_specialization": getattr(user, "subject_specialization", None),
        "created_at": str(user.created_at) if user.created_at else None,
    }

@router.get("/")
def get_all_users(role: str = None, db: Session = Depends(get_db),
                  current_user: User = Depends(require_admin)):
    q = db.query(User)
    if role: q = q.filter(User.role == role)
    return [_u(u) for u in q.all()]

@router.get("/me")
def get_me(db: Session = Depends(get_db), current_user: User = Depends(get_current_user)):
    """Get current user's full profile."""
    return _u(current_user)

@router.put("/me")
def update_me(data: UpdateProfileSchema, db: Session = Depends(get_db),
              current_user: User = Depends(get_current_user)):
    """Update current user's own profile."""
    user = db.query(User).filter(User.id == current_user.id).first()
    if not user: raise HTTPException(404, "User not found")
    if data.firstname               is not None: user.firstname               = data.firstname
    if data.lastname                is not None: user.lastname                = data.lastname
    if data.phone                   is not None: user.phone                   = data.phone
    if data.board                   is not None: user.board                   = data.board
    if data.standard                is not None: user.standard                = data.standard
    if data.parent_id               is not None: user.parent_id               = data.parent_id
    if data.salary                  is not None: user.salary                  = data.salary
    if data.subject_specialization  is not None: user.subject_specialization  = data.subject_specialization
    db.commit(); db.refresh(user)
    return _u(user)

@router.get("/me/children")
def my_children(db: Session = Depends(get_db), current_user: User = Depends(get_current_user)):
    """Parent gets their linked children."""
    children = db.query(User).filter(User.parent_id == current_user.id).all()
    return [_u(c) for c in children]

@router.get("/{user_id}")
def get_user(user_id: int, db: Session = Depends(get_db),
             current_user: User = Depends(get_current_user)):
    user = db.query(User).filter(User.id == user_id).first()
    if not user: raise HTTPException(404, "Not found")
    return _u(user)

@router.put("/{user_id}")
def update_user(user_id: int, data: dict, db: Session = Depends(get_db),
                current_user: User = Depends(get_current_user)):
    # Only admins or the user themselves can update
    if current_user.role != "admin" and current_user.id != user_id:
        raise HTTPException(403, "Not authorized")
    user = db.query(User).filter(User.id == user_id).first()
    if not user: raise HTTPException(404, "Not found")
    allowed = ["firstname", "lastname", "phone", "board", "standard",
               "parent_id", "salary", "subject_specialization"]
    for k, v in data.items():
        if k in allowed: setattr(user, k, v)
    db.commit(); db.refresh(user)
    return _u(user)

@router.get("/{user_id}/children")
def get_children(user_id: int, db: Session = Depends(get_db),
                 current_user: User = Depends(get_current_user)):
    children = db.query(User).filter(User.parent_id == user_id).all()
    return [_u(c) for c in children]