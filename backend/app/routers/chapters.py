from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from pydantic import BaseModel
from typing import Optional
from app.database import get_db
from app.models.models import Chapter, Material, Course, Quiz
from app.auth import require_teacher, require_admin, get_current_user

router = APIRouter()

class ChapterSchema(BaseModel):
    title    : str
    order    : int = 0
    course_id: int
    quiz_id  : Optional[int] = None

class AssignQuizBody(BaseModel):
    quiz_id: int

@router.get("/")
def get_chapters(course_id: int, db: Session = Depends(get_db)):
    chapters = db.query(Chapter).filter(Chapter.course_id == course_id).order_by(Chapter.order).all()
    return [_ch(ch) for ch in chapters]

@router.post("/", status_code=201)
def create_chapter(data: ChapterSchema, db: Session = Depends(get_db),
                   current_user=Depends(require_teacher)):
    chapter = Chapter(title=data.title, order=data.order,
                      course_id=data.course_id, quiz_id=data.quiz_id)
    db.add(chapter); db.commit(); db.refresh(chapter)
    return _ch(chapter)

@router.put("/{chapter_id}")
def update_chapter(chapter_id: int, data: ChapterSchema,
                   db: Session = Depends(get_db), current_user=Depends(require_teacher)):
    ch = db.query(Chapter).filter(Chapter.id == chapter_id).first()
    if not ch: raise HTTPException(404, "Not found")
    ch.title = data.title; ch.order = data.order; ch.quiz_id = data.quiz_id
    db.commit()
    return _ch(ch)

@router.put("/{chapter_id}/assign-quiz")
def assign_quiz(chapter_id: int, data: AssignQuizBody,
                db: Session = Depends(get_db),
                current_user=Depends(require_teacher)):
    ch = db.query(Chapter).filter(Chapter.id == chapter_id).first()
    if not ch: raise HTTPException(404, "Chapter not found")
    quiz = db.query(Quiz).filter(Quiz.id == data.quiz_id).first()
    if not quiz: raise HTTPException(404, "Quiz not found")
    ch.quiz_id = data.quiz_id; db.commit()
    return {"message": f"Quiz {data.quiz_id} assigned to chapter {chapter_id}"}

@router.delete("/{chapter_id}")
def delete_chapter(chapter_id: int, db: Session = Depends(get_db),
                   current_user=Depends(get_current_user)):
    ch = db.query(Chapter).filter(Chapter.id == chapter_id).first()
    if not ch: raise HTTPException(404, "Not found")
    db.delete(ch); db.commit()
    return {"message": "Deleted"}

def _ch(ch: Chapter):
    return {
        "id": ch.id, "title": ch.title, "order": ch.order,
        "course_id": ch.course_id, "quiz_id": ch.quiz_id,
        "materials": [{"id": m.id, "title": m.title, "material_type": m.material_type,
                       "url": m.url, "duration": m.duration, "order": m.order, "is_free": m.is_free}
                      for m in ch.materials]
    }
