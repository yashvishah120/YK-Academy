from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from pydantic import BaseModel
from app.database import get_db
from app.models.models import FAQ
from app.auth import require_admin

router = APIRouter()

class FAQSchema(BaseModel):
    question: str
    answer  : str
    order   : int = 0

@router.get("/")
def get_faqs(db: Session = Depends(get_db)):
    faqs = db.query(FAQ).order_by(FAQ.order).all()
    return [{"id": f.id, "question": f.question, "answer": f.answer} for f in faqs]

@router.post("/", status_code=201)
def create_faq(data: FAQSchema, db: Session = Depends(get_db), admin=Depends(require_admin)):
    faq = FAQ(**data.dict())
    db.add(faq)
    db.commit()
    db.refresh(faq)
    return {"id": faq.id, "question": faq.question, "answer": faq.answer}

@router.put("/{faq_id}")
def update_faq(faq_id: int, data: FAQSchema, db: Session = Depends(get_db), admin=Depends(require_admin)):
    faq = db.query(FAQ).filter(FAQ.id == faq_id).first()
    if not faq: raise HTTPException(404, "FAQ not found")
    faq.question = data.question
    faq.answer   = data.answer
    faq.order    = data.order
    db.commit()
    return {"id": faq.id, "question": faq.question, "answer": faq.answer}

@router.delete("/{faq_id}")
def delete_faq(faq_id: int, db: Session = Depends(get_db), admin=Depends(require_admin)):
    faq = db.query(FAQ).filter(FAQ.id == faq_id).first()
    if not faq: raise HTTPException(404, "FAQ not found")
    db.delete(faq)
    db.commit()
    return {"message": "Deleted"}