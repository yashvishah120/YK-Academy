from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from pydantic import BaseModel
from typing import Optional
from app.database import get_db
from app.models.models import Subject, Standard
from app.auth import get_current_user, require_admin, require_teacher

router = APIRouter()

class SubjectSchema(BaseModel):
    name       : str
    icon       : Optional[str] = None
    color      : Optional[str] = None
    standard_id: int

@router.get("/")
def get_all_subjects(standard_id: Optional[int] = None, db: Session = Depends(get_db)):
    q = db.query(Subject)
    if standard_id:
        q = q.filter(Subject.standard_id == standard_id)
    return [_s(s) for s in q.all()]

@router.get("/{subject_id}")
def get_subject(subject_id: int, db: Session = Depends(get_db)):
    s = db.query(Subject).filter(Subject.id == subject_id).first()
    if not s:
        raise HTTPException(404, "Subject not found")
    return _s(s)

@router.post("/", status_code=201)
def create_subject(data: SubjectSchema, db: Session = Depends(get_db), current_user=Depends(require_admin)):
    subject = Subject(**data.dict())
    db.add(subject)
    db.commit()
    db.refresh(subject)
    return _s(subject)

@router.put("/{subject_id}")
def update_subject(subject_id: int, data: SubjectSchema, db: Session = Depends(get_db), current_user=Depends(require_admin)):
    s = db.query(Subject).filter(Subject.id == subject_id).first()
    if not s:
        raise HTTPException(404, "Subject not found")
    for k, v in data.dict().items():
        setattr(s, k, v)
    db.commit()
    return _s(s)

@router.delete("/{subject_id}")
def delete_subject(subject_id: int, db: Session = Depends(get_db), current_user=Depends(require_admin)):
    s = db.query(Subject).filter(Subject.id == subject_id).first()
    if not s:
        raise HTTPException(404, "Subject not found")
    db.delete(s)
    db.commit()
    return {"message": "Deleted"}

def _s(s: Subject):
    return {
        "id": s.id, "name": s.name,
        "icon": s.icon, "standard_id": s.standard_id,
        "color": s.color,
    }